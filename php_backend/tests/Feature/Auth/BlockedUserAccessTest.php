<?php

declare(strict_types=1);

use App\Enums\UserStatus;
use App\Filament\Resources\UserResource\Pages\ListUsers;
use App\Modules\Auth\Models\User;
use Livewire\Livewire;

/*
| C6 (аудит 27.11.2026): блокировка в админке должна отзывать доступ к API —
| middleware проверяет статус, blockAction отзывает Sanctum-токены.
*/

it('rejects API requests with a blocked user token', function () {
    $user = User::factory()->create();
    $token = $user->createToken('device')->plainTextToken;

    $user->update(['status' => UserStatus::Blocked]);

    $this->withHeader('Authorization', 'Bearer '.$token)
        ->getJson('/api/v1/auth/me')
        ->assertStatus(403)
        ->assertJsonPath('errors.code', 'account_blocked')
        ->assertJsonPath('message', 'Аккаунт заблокирован.');
});

it('rejects API requests with a deleted user token', function () {
    $user = User::factory()->create();
    $token = $user->createToken('device')->plainTextToken;

    $user->update(['status' => UserStatus::Deleted]);

    $this->withHeader('Authorization', 'Bearer '.$token)
        ->getJson('/api/v1/auth/me')
        ->assertStatus(403)
        ->assertJsonPath('errors.code', 'account_blocked');
});

it('keeps API access for active users', function () {
    $user = User::factory()->create();
    $token = $user->createToken('device')->plainTextToken;

    $this->withHeader('Authorization', 'Bearer '.$token)
        ->getJson('/api/v1/auth/me')
        ->assertOk();
});

it('block action revokes all user tokens', function () {
    $this->actingAs(User::factory()->admin()->create());
    $user = User::factory()->create();
    $user->createToken('device-1');
    $user->createToken('device-2');

    Livewire::test(ListUsers::class)
        ->callTableAction('block', $user)
        ->assertNotified();

    expect($user->fresh()->status)->toBe(UserStatus::Blocked)
        ->and($user->tokens()->count())->toBe(0);
});
