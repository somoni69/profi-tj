<?php

declare(strict_types=1);

use App\Modules\Auth\Models\User;
use App\Modules\Chat\Models\Chat;
use App\Modules\Orders\Models\Order;
use App\Modules\Orders\Models\OrderBid;
use App\Modules\Specialist\Services\SpecialistSocialsService;
use Laravel\Sanctum\Sanctum;
use Tests\Feature\Specialist\Support\CreatesMasters;

/*
| «Проверено» за Instagram или Telegram. Сами имена видят только мастер и админ.
*/

it('gives the badge for a handle and takes it away with the last one', function (): void {
    $profile = CreatesMasters::make();
    Sanctum::actingAs($profile->user);

    $this->getJson('/api/v1/specialist/socials')
        ->assertOk()
        ->assertExactJson(['data' => ['instagram' => null, 'telegram' => null, 'verified' => false, 'revoked_reason' => null]]);

    $this->putJson('/api/v1/specialist/socials', [
        'instagram' => 'https://www.instagram.com/Usto.Ali/?igsh=1',
        'telegram' => '@Usto_Ali',
    ])
        ->assertOk()
        ->assertExactJson(['data' => ['instagram' => 'usto.ali', 'telegram' => 'usto_ali', 'verified' => true, 'revoked_reason' => null]]);

    expect($profile->fresh()->is_verified_passport)->toBeTrue()
        ->and($profile->fresh()->socials_added_at)->not->toBeNull();

    $this->putJson('/api/v1/specialist/socials', ['instagram' => null, 'telegram' => 'usto_ali'])
        ->assertOk()
        ->assertJsonPath('data.verified', true);

    $this->putJson('/api/v1/specialist/socials', ['instagram' => null, 'telegram' => ''])
        ->assertOk()
        ->assertJsonPath('data.telegram', null)
        ->assertJsonPath('data.verified', false);

    expect($profile->fresh()->is_verified_passport)->toBeFalse()
        ->and($profile->fresh()->socials_added_at)->toBeNull();
});

it('creates the profile when the master has none yet', function (): void {
    $master = User::factory()->specialist()->create();
    Sanctum::actingAs($master);

    $this->getJson('/api/v1/specialist/socials')->assertOk()->assertJsonPath('data.verified', false);
    $this->putJson('/api/v1/specialist/socials', ['instagram' => 'usto.ali', 'telegram' => null])
        ->assertOk()
        ->assertJsonPath('data.verified', true);

    expect($master->fresh()->specialistProfile->instagram_username)->toBe('usto.ali');
});

it('rejects a wrong handle on its own field', function (): void {
    $profile = CreatesMasters::make();
    Sanctum::actingAs($profile->user);

    $this->putJson('/api/v1/specialist/socials', ['instagram' => 'усто али', 'telegram' => 'usto_ali'])
        ->assertUnprocessable()
        ->assertJsonValidationErrors('instagram')
        ->assertJsonMissingValidationErrors('telegram');

    $this->putJson('/api/v1/specialist/socials', ['instagram' => null, 'telegram' => 'abc'])
        ->assertUnprocessable()
        ->assertJsonValidationErrors(['telegram' => 'Укажите имя в Telegram']);

    $this->putJson('/api/v1/specialist/socials', ['instagram' => ['a'], 'telegram' => null])
        ->assertUnprocessable()
        ->assertJsonValidationErrors('instagram');

    // Оба поля обязаны быть в запросе: пропущенное нельзя принять за «убрать».
    $this->putJson('/api/v1/specialist/socials', ['instagram' => 'usto.ali'])
        ->assertUnprocessable()
        ->assertJsonValidationErrors('telegram');

    expect($profile->fresh()->instagram_username)->toBeNull()
        ->and($profile->fresh()->is_verified_passport)->toBeFalse();
});

it('is closed to guests and clients', function (): void {
    $this->getJson('/api/v1/specialist/socials')->assertUnauthorized();
    $this->putJson('/api/v1/specialist/socials', [])->assertUnauthorized();

    Sanctum::actingAs(User::factory()->create());

    $this->getJson('/api/v1/specialist/socials')->assertForbidden();
    $this->putJson('/api/v1/specialist/socials', ['instagram' => 'usto.ali', 'telegram' => null])->assertForbidden();
});

it('keeps a revoked badge off until an admin restores it', function (): void {
    $profile = CreatesMasters::make();
    $socials = app(SpecialistSocialsService::class);
    $socials->update($profile->user_id, 'usto.ali', null);

    expect($socials->revoke($profile->user_id, 'Чужой аккаунт'))->toBeTrue();

    Sanctum::actingAs($profile->user);

    $this->putJson('/api/v1/specialist/socials', ['instagram' => null, 'telegram' => null])->assertOk();
    $this->putJson('/api/v1/specialist/socials', ['instagram' => 'novoe.imya', 'telegram' => 'usto_ali'])
        ->assertOk()
        ->assertJsonPath('data.instagram', 'novoe.imya')
        ->assertJsonPath('data.verified', false)
        ->assertJsonPath('data.revoked_reason', 'Чужой аккаунт');

    expect($socials->restore($profile->user_id))->toBeTrue();

    $this->getJson('/api/v1/specialist/socials')
        ->assertOk()
        ->assertJsonPath('data.verified', true)
        ->assertJsonPath('data.revoked_reason', null);
});

it('keeps a badge given by passport while nothing changes', function (): void {
    $profile = CreatesMasters::make(['is_verified_passport' => true]);
    Sanctum::actingAs($profile->user);

    $this->putJson('/api/v1/specialist/socials', ['instagram' => null, 'telegram' => null])
        ->assertOk()
        ->assertJsonPath('data.verified', true);

    expect($profile->fresh()->is_verified_passport)->toBeTrue();
});

it('ignores badge fields sent to the profile endpoint', function (): void {
    $profile = CreatesMasters::make(['badge_revoked_at' => now(), 'badge_revoked_reason' => 'Чужой аккаунт']);
    Sanctum::actingAs($profile->user);

    $this->putJson('/api/v1/specialist/profile', [
        'bio' => 'Сантехник',
        'is_verified_passport' => true,
        'instagram_username' => 'usto.ali',
        'badge_revoked_at' => null,
    ])->assertOk()->assertJsonPath('data.is_verified_passport', false);

    $fresh = $profile->fresh();

    expect($fresh->bio)->toBe('Сантехник')
        ->and($fresh->is_verified_passport)->toBeFalse()
        ->and($fresh->instagram_username)->toBeNull()
        ->and($fresh->badge_revoked_at)->not->toBeNull();
});

it('never shows handles to clients', function (): void {
    $profile = CreatesMasters::make([
        'instagram_username' => 'secret.insta',
        'telegram_username' => 'secret_tg',
        'socials_added_at' => now(),
        'is_verified_passport' => true,
    ]);
    $client = User::factory()->create();
    $order = Order::factory()->create(['client_id' => $client->id]);
    OrderBid::factory()->create([
        'order_id' => $order->id,
        'specialist_id' => $profile->user_id,
        'status' => 'contacts_exchanged',
    ]);
    Chat::factory()->create([
        'order_id' => $order->id,
        'client_id' => $client->id,
        'specialist_id' => $profile->user_id,
    ]);

    Sanctum::actingAs($client);

    foreach ([
        '/api/v1/specialists',
        "/api/v1/specialists/{$profile->user_id}",
        "/api/v1/orders/{$order->id}",
        "/api/v1/orders/{$order->id}/bids",
        '/api/v1/chats',
    ] as $url) {
        $body = $this->getJson($url)->assertOk()->getContent();

        // Мастер в ответе есть, а его имён в соцсетях нет.
        expect($body)->toContain($profile->user_id)
            ->and($body)->not->toContain('secret')
            ->and($body)->not->toContain('instagram')
            ->and($body)->not->toContain('telegram')
            ->and($body)->not->toContain('badge_revoked');
    }

    expect($profile->fresh()->toJson())->not->toContain('secret');
});

it('throttles socials per user', function (): void {
    Sanctum::actingAs(CreatesMasters::make()->user);

    for ($i = 0; $i < 20; $i++) {
        $this->getJson('/api/v1/specialist/socials')->assertOk();
    }

    $this->getJson('/api/v1/specialist/socials')->assertTooManyRequests();
});
