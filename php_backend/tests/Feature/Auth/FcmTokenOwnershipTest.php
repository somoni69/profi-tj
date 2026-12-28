<?php

declare(strict_types=1);

use App\Modules\Auth\Models\User;

/*
| Токен FCM — это устройство, а не человек. Выход без сети или истёкшая сессия
| не стирают его у прежнего владельца, и на телефон следующего пользователя
| приходили чужие push: имена, заказы, текст сообщений.
*/

it('moves the device token to the account that registered it last', function (): void {
    $previous = User::factory()->create(['fcm_token' => 'shared-device']);
    $other = User::factory()->create(['fcm_token' => 'other-device']);
    $current = User::factory()->create();
    $token = $current->createToken('api', ['api'])->plainTextToken;

    $this->patchJson('/api/v1/auth/fcm-token', ['fcm_token' => 'shared-device'], ['Authorization' => 'Bearer '.$token])
        ->assertNoContent();

    expect($current->fresh()->fcm_token)->toBe('shared-device')
        ->and($previous->fresh()->fcm_token)->toBeNull()
        ->and($other->fresh()->fcm_token)->toBe('other-device');
});

it('keeps other devices when a user clears his own token', function (): void {
    $other = User::factory()->create(['fcm_token' => 'other-device']);
    $current = User::factory()->create(['fcm_token' => 'my-device']);
    $token = $current->createToken('api', ['api'])->plainTextToken;

    $this->patchJson('/api/v1/auth/fcm-token', ['fcm_token' => null], ['Authorization' => 'Bearer '.$token])
        ->assertNoContent();

    expect($current->fresh()->fcm_token)->toBeNull()
        ->and($other->fresh()->fcm_token)->toBe('other-device');
});
