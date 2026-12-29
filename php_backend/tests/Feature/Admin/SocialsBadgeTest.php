<?php

declare(strict_types=1);

use App\Modules\Auth\Models\User;
use App\Modules\Notifications\Models\UserNotification;
use App\Support\Admin\AdminAction;
use App\Support\Contracts\PushNotifierInterface;
use Laravel\Sanctum\Sanctum;
use Tests\Feature\Admin\FakePushNotifier;
use Tests\Feature\Specialist\Support\CreatesMasters;

/*
| Бейдж «Проверено» в панели: список мастеров с Instagram или Telegram,
| отзыв с причиной и возврат.
*/

beforeEach(function (): void {
    $this->push = new FakePushNotifier;
    $this->app->instance(PushNotifierInterface::class, $this->push);
});

it('lists masters with a handle, newest first, in the desk and in the search', function (): void {
    CreatesMasters::make();
    $older = CreatesMasters::make([
        'instagram_username' => 'usto.ali',
        'socials_added_at' => '2026-12-27 08:00:00',
        'badge_revoked_at' => now(),
        'badge_revoked_reason' => 'Чужой аккаунт',
    ]);
    $newer = CreatesMasters::make(
        ['telegram_username' => 'usto_vali', 'socials_added_at' => '2026-12-28 08:00:00', 'is_verified_passport' => true],
        ['name' => 'Вали', 'phone' => '+992900111444'],
    );

    Sanctum::actingAs(User::factory()->admin()->create(), ['panel']);

    $desk = $this->getJson('/api/v1/admin/desk')
        ->assertOk()
        ->assertJsonMissingPath('data.stats.pendingKyc')
        ->assertJsonPath('data.totals.verifications', 2);
    $list = $this->getJson('/api/v1/admin/verifications')
        ->assertOk()
        ->assertJsonPath('meta.total', 2);

    expect($list->json('data'))->toBe($desk->json('data.verifications'))
        ->and($list->json('data.0'))->toBe([
            'id' => $newer->user_id,
            'userName' => 'Вали',
            'phone' => '+992900111444',
            'instagram' => null,
            'telegram' => 'usto_vali',
            'status' => 'approved',
            'submittedOn' => '2026-12-28',
            'reason' => null,
        ])
        ->and($list->json('data.1.id'))->toBe($older->user_id)
        ->and($list->json('data.1.status'))->toBe('rejected')
        ->and($list->json('data.1.reason'))->toBe('Чужой аккаунт');
});

it('revokes and restores the badge, logs both and tells the master', function (): void {
    $admin = User::factory()->admin()->create();
    $profile = CreatesMasters::make([
        'instagram_username' => 'usto.ali',
        'socials_added_at' => now(),
        'is_verified_passport' => true,
    ]);
    $url = "/api/v1/admin/verifications/{$profile->user_id}";

    Sanctum::actingAs($admin, ['panel']);

    // Возвращать нечего: бейдж на месте.
    $this->postJson("{$url}/approve")->assertUnprocessable();
    $this->postJson("{$url}/reject")->assertUnprocessable()->assertJsonValidationErrors('reason');

    $this->postJson("{$url}/reject", ['reason' => 'Чужой аккаунт'])->assertOk();
    expect($profile->fresh()->is_verified_passport)->toBeFalse()
        ->and($profile->fresh()->badge_revoked_reason)->toBe('Чужой аккаунт');

    $this->postJson("{$url}/reject", ['reason' => 'Ещё раз'])->assertUnprocessable();

    $this->postJson("{$url}/approve")->assertOk();
    expect($profile->fresh()->is_verified_passport)->toBeTrue()
        ->and($profile->fresh()->badge_revoked_at)->toBeNull()
        ->and($profile->fresh()->badge_revoked_reason)->toBeNull();

    $revoke = AdminAction::query()->where('action', 'kyc.revoke')->sole();
    $approve = AdminAction::query()->where('action', 'kyc.approve')->sole();

    expect($revoke->target_type)->toBe('verification')
        ->and($revoke->target_id)->toBe($profile->user_id)
        ->and($revoke->actor_id)->toBe($admin->id)
        ->and($revoke->meta)->toBe(['reason' => 'Чужой аккаунт'])
        ->and($approve->target_id)->toBe($profile->user_id)
        ->and(AdminAction::query()->count())->toBe(2);

    expect(UserNotification::query()->where('user_id', $profile->user_id)->pluck('type')->all())
        ->toEqualCanonicalizing(['verification_revoked', 'verification_approved'])
        ->and($this->push->sent)->toHaveCount(2)
        ->and($this->push->sent[0]['user_id'])->toBe($profile->user_id)
        ->and($this->push->sent[0]['body'])->toContain('Чужой аккаунт')
        ->and($this->push->sent[1]['title'])->toBe('Проверено');
});

it('does not restore a badge when the master has removed both handles', function (): void {
    $profile = CreatesMasters::make(['badge_revoked_at' => now(), 'badge_revoked_reason' => 'Чужой аккаунт']);

    Sanctum::actingAs(User::factory()->admin()->create(), ['panel']);

    $this->postJson("/api/v1/admin/verifications/{$profile->user_id}/approve")->assertUnprocessable();

    expect($profile->fresh()->is_verified_passport)->toBeFalse();
});

it('keeps handles and decisions away from a moderator', function (): void {
    $profile = CreatesMasters::make([
        'telegram_username' => 'usto_vali',
        'socials_added_at' => now(),
        'is_verified_passport' => true,
    ]);

    Sanctum::actingAs(User::factory()->create(['role' => 'moderator']), ['panel']);

    $desk = $this->getJson('/api/v1/admin/desk')->assertOk()->assertJsonPath('data.verifications', []);
    expect($desk->getContent())->not->toContain('usto_vali');

    $this->getJson('/api/v1/admin/verifications')->assertForbidden();
    $this->postJson("/api/v1/admin/verifications/{$profile->user_id}/reject", ['reason' => 'Нет'])->assertForbidden();
    $this->postJson("/api/v1/admin/verifications/{$profile->user_id}/approve")->assertForbidden();

    expect($profile->fresh()->is_verified_passport)->toBeTrue();
});

it('lists and revokes an old passport badge without handles', function (): void {
    $legacy = CreatesMasters::make(['is_verified_passport' => true], ['name' => 'Старый бейдж']);
    $fresh = CreatesMasters::make(['instagram_username' => 'usto.ali', 'socials_added_at' => now(), 'is_verified_passport' => true]);
    CreatesMasters::make();

    Sanctum::actingAs(User::factory()->admin()->create(), ['panel']);

    $rows = $this->getJson('/api/v1/admin/verifications')->assertOk()->json('data');
    expect(array_column($rows, 'id'))->toBe([$fresh->user_id, $legacy->user_id])
        ->and($rows[1])->toBe([
            'id' => $legacy->user_id,
            'userName' => 'Старый бейдж',
            'phone' => $legacy->user->phone,
            'instagram' => null,
            'telegram' => null,
            'status' => 'approved',
            'submittedOn' => '',
            'reason' => null,
        ])
        ->and($this->getJson('/api/v1/admin/desk')->json('data.verifications'))->toBe($rows);

    $this->postJson("/api/v1/admin/verifications/{$legacy->user_id}/reject", ['reason' => 'Не мастер'])->assertOk();

    expect($legacy->fresh()->is_verified_passport)->toBeFalse()
        ->and($legacy->fresh()->badge_revoked_reason)->toBe('Не мастер');
    $this->getJson('/api/v1/admin/verifications')->assertJsonPath('meta.total', 1);
});
