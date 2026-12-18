<?php

declare(strict_types=1);

use App\Enums\VerificationStatus;
use App\Filament\Resources\PassportVerificationResource\Pages\ViewPassportVerification;
use App\Filament\Resources\UserResource\Pages\ListUsers;
use App\Filament\Support\AdminAccess;
use App\Modules\Auth\Models\User;
use App\Modules\Verification\Models\PassportVerification;
use App\Support\Admin\AdminAction;
use App\Support\Admin\AdminActionLog;
use Illuminate\Support\Facades\Storage;
use Laravel\Sanctum\Sanctum;
use Livewire\Livewire;

/*
| Журнал действий администраторов: запись из деска и Filament, append-only
| (переживает удаление аккаунта админа), чтение — только для роли admin.
*/

it('records a desk action in the journal', function (): void {
    $admin = User::factory()->admin()->create(['name' => 'Админ Али']);
    $client = User::factory()->create();

    Sanctum::actingAs($admin, ['panel']);

    $this->postJson("/api/v1/admin/users/{$client->id}/block")->assertOk();

    $row = AdminAction::query()->sole();

    expect($row->action)->toBe('user.block')
        ->and($row->target_type)->toBe('user')
        ->and($row->target_id)->toBe($client->id)
        ->and($row->meta)->toBe(['from' => 'active', 'to' => 'blocked'])
        ->and($row->actor_id)->toBe($admin->id)
        ->and($row->actor_name)->toBe('Админ Али')
        ->and($row->id)->toBeUuidV7()
        ->and($row->created_at)->not->toBeNull();
});

it('writes the same journal row from a filament-like service call', function (): void {
    $admin = User::factory()->admin()->create(['name' => 'Админ Али']);
    $client = User::factory()->create();

    auth()->setUser($admin);

    app(AdminActionLog::class)->record(
        AdminAccess::user(),
        'user.block',
        'user',
        $client->id,
        ['from' => 'active', 'to' => 'blocked'],
    );

    $row = AdminAction::query()->sole();

    expect($row->action)->toBe('user.block')
        ->and($row->target_type)->toBe('user')
        ->and($row->target_id)->toBe($client->id)
        ->and($row->meta)->toBe(['from' => 'active', 'to' => 'blocked'])
        ->and($row->actor_id)->toBe($admin->id);
});

it('records a filament table action in the same journal', function (): void {
    $admin = User::factory()->admin()->create(['name' => 'Админ Али']);
    $client = User::factory()->create();

    $this->actingAs($admin);

    Livewire::test(ListUsers::class)
        ->callTableAction('block', $client)
        ->assertNotified();

    $row = AdminAction::query()->sole();

    expect($row->action)->toBe('user.block')
        ->and($row->target_type)->toBe('user')
        ->and($row->target_id)->toBe($client->id)
        ->and($row->meta)->toBe(['from' => 'active', 'to' => 'blocked'])
        ->and($row->actor_id)->toBe($admin->id)
        ->and($row->actor_name)->toBe('Админ Али');
});

it('does not log an action that failed', function (): void {
    $admin = User::factory()->admin()->create();
    $client = User::factory()->blocked()->create();

    Sanctum::actingAs($admin, ['panel']);

    // Повторная блокировка заведомо неуспешна — следа в журнале быть не должно.
    $this->postJson("/api/v1/admin/users/{$client->id}/block")->assertStatus(422);

    expect(AdminAction::query()->count())->toBe(0);
});

it('records a filament page action in the same journal', function (): void {
    // Фото паспорта в карточке заявки тянутся из private_kyc — в тестах диск
    // подменяем, иначе страница уходит в S3.
    Storage::fake('private_kyc');

    $admin = User::factory()->admin()->create();
    $verification = PassportVerification::factory()->create();

    $this->actingAs($admin);

    Livewire::test(ViewPassportVerification::class, ['record' => $verification->id])
        ->callAction('approve')
        ->assertNotified();

    $row = AdminAction::query()->sole();

    expect($row->action)->toBe('kyc.approve')
        ->and($row->target_type)->toBe('verification')
        ->and($row->target_id)->toBe($verification->id)
        ->and($row->actor_id)->toBe($admin->id);
});

it('records the badge revocation in the journal', function (): void {
    // Фото паспорта тянутся из private_kyc — в тестах диск подменяем.
    Storage::fake('private_kyc');

    $admin = User::factory()->admin()->create();
    $verification = PassportVerification::factory()->create([
        'status' => VerificationStatus::Approved,
    ]);

    $this->actingAs($admin);

    Livewire::test(ViewPassportVerification::class, ['record' => $verification->id])
        ->callAction('revoke', ['rejection_reason' => 'Фото подменено'])
        ->assertNotified();

    $row = AdminAction::query()->sole();

    expect($row->action)->toBe('kyc.revoke')
        ->and($row->target_type)->toBe('verification')
        ->and($row->target_id)->toBe($verification->id)
        ->and($row->meta['reason'])->toBe('Фото подменено');
});

it('keeps the journal row when the admin account is deleted', function (): void {
    $admin = User::factory()->admin()->create(['name' => 'Админ Али']);

    auth()->setUser($admin);

    app(AdminActionLog::class)->record($admin, 'user.block', 'user', 'user-1', ['from' => 'active', 'to' => 'blocked']);

    $admin->forceDelete();

    $row = AdminAction::query()->sole();

    expect($row->actor_id)->toBeNull()
        ->and($row->actor_name)->toBe('Админ Али')
        ->and($row->action)->toBe('user.block')
        ->and($row->target_id)->toBe('user-1');
});

it('lists the journal for an admin with pagination', function (): void {
    $admin = User::factory()->admin()->create();

    Sanctum::actingAs($admin, ['panel']);

    for ($i = 0; $i < 25; $i++) {
        app(AdminActionLog::class)->record($admin, 'user.block', 'user', (string) $i);
    }

    $response = $this->getJson('/api/v1/admin/actions')->assertOk();

    expect($response->json('data'))->toHaveCount(20)
        ->and($response->json('meta.total'))->toBe(25)
        ->and($response->json('meta.current_page'))->toBe(1)
        ->and($response->json('meta.per_page'))->toBe(20)
        ->and($response->json('meta.last_page'))->toBe(2)
        ->and($response->json('links'))->toHaveKeys(['first', 'last', 'prev', 'next']);
});

it('keeps the freshest journal entries on top', function (): void {
    $admin = User::factory()->admin()->create();

    Sanctum::actingAs($admin, ['panel']);

    // Моменты времени считаем до travelTo(): внутри замороженного времени
    // now() уже смещён, и второй пересчёт дал бы более ранний момент.
    $older = now()->subDays(2);
    $newer = now()->subDay();

    $this->travelTo($older);
    app(AdminActionLog::class)->record($admin, 'user.block', 'user', 'old');

    $this->travelTo($newer);
    app(AdminActionLog::class)->record($admin, 'user.unblock', 'user', 'new');

    $this->travelBack();

    $response = $this->getJson('/api/v1/admin/actions')->assertOk();

    expect($response->json('data.0.target_id'))->toBe('new')
        ->and($response->json('data.1.target_id'))->toBe('old');
});

it('filters the journal by action and by date', function (): void {
    $admin = User::factory()->admin()->create();

    Sanctum::actingAs($admin, ['panel']);

    $older = now()->subDays(3);
    $newer = now()->subDay();

    $this->travelTo($older);
    app(AdminActionLog::class)->record($admin, 'user.block', 'user', 'old');

    $this->travelTo($newer);
    app(AdminActionLog::class)->record($admin, 'user.unblock', 'user', 'new');

    $this->travelBack();

    $byAction = $this->getJson('/api/v1/admin/actions?action=user.block')->assertOk();

    expect($byAction->json('data'))->toHaveCount(1)
        ->and($byAction->json('data.0.action'))->toBe('user.block')
        ->and($byAction->json('meta.total'))->toBe(1);

    $byDate = $this->getJson('/api/v1/admin/actions?from='.now()->subDays(2)->toDateString())->assertOk();

    expect($byDate->json('data'))->toHaveCount(1)
        ->and($byDate->json('data.0.action'))->toBe('user.unblock');
});

it('forbids a moderator and a non-admin from the journal', function (): void {
    $this->getJson('/api/v1/admin/actions')->assertUnauthorized();

    Sanctum::actingAs(User::factory()->create(['role' => 'moderator']), ['panel']);

    $this->getJson('/api/v1/admin/actions')->assertForbidden();

    Sanctum::actingAs(User::factory()->create(), ['panel']);

    $this->getJson('/api/v1/admin/actions')->assertForbidden();
});

it('treats an empty date filter as no filter', function (): void {
    $admin = User::factory()->admin()->create();

    Sanctum::actingAs($admin, ['panel']);

    app(AdminActionLog::class)->record($admin, 'user.block', 'user', 'user-1');

    $this->getJson('/api/v1/admin/actions?from=&to=')
        ->assertOk()
        ->assertJsonPath('meta.total', 1);
});

it('returns meta as a json object', function (): void {
    $admin = User::factory()->admin()->create();

    Sanctum::actingAs($admin, ['panel']);

    app(AdminActionLog::class)->record($admin, 'user.block', 'user', 'user-1', ['from' => 'active', 'to' => 'blocked']);

    $response = $this->getJson('/api/v1/admin/actions')->assertOk();

    expect($response->json('data.0.meta'))->toBe(['from' => 'active', 'to' => 'blocked'])
        ->and($response->getContent())->toContain('"meta":{"from":"active","to":"blocked"}');
});
