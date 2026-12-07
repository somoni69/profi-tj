<?php

declare(strict_types=1);

use App\Enums\AdminRole;
use App\Modules\Auth\Models\User;

it('выдаёт роль admin по умолчанию', function (): void {
    $user = User::factory()->create();

    $this->artisan('profi:make-admin', ['phone' => $user->phone])
        ->assertSuccessful();

    $fresh = $user->fresh();

    expect($fresh->role)->toBe(AdminRole::Admin)
        ->and($fresh->is_admin)->toBeTrue();
});

it('выдаёт роль moderator без флага is_admin', function (): void {
    $user = User::factory()->create();

    $this->artisan('profi:make-admin', [
        'phone' => $user->phone,
        '--role' => 'moderator',
    ])->assertSuccessful();

    $fresh = $user->fresh();

    expect($fresh->role)->toBe(AdminRole::Moderator)
        ->and($fresh->is_admin)->toBeFalse();

    $this->actingAs($fresh);

    $this->get('/admin')->assertOk();
});

it('отклоняет роль вне admin и moderator', function (): void {
    $user = User::factory()->create();

    $this->artisan('profi:make-admin', [
        'phone' => $user->phone,
        '--role' => 'client',
    ])->assertFailed();

    expect($user->fresh()->role)->toBe(AdminRole::Client);
});

it('сообщает, если пользователя нет', function (): void {
    $this->artisan('profi:make-admin', ['phone' => '+992900000099'])
        ->assertFailed();
});
