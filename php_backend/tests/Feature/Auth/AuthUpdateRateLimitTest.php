<?php

declare(strict_types=1);

use App\Modules\Auth\Models\User;

/*
| Лимит на PATCH /auth/* (аудит B-L7): смена активной роли, локали и
| fcm-токена ограничены 20 запросами в минуту на пользователя.
*/

it('limits PATCH /auth/role to 20 requests per minute', function (): void {
    $user = User::factory()->create();
    $token = $user->createToken('api')->plainTextToken;
    $headers = ['Authorization' => 'Bearer '.$token];

    for ($i = 1; $i <= 20; $i++) {
        $this->patchJson('/api/v1/auth/role', ['active_role' => 'client'], $headers)->assertOk();
    }

    $this->patchJson('/api/v1/auth/role', ['active_role' => 'client'], $headers)
        ->assertStatus(429);
});

it('shares the auth-update limit between all PATCH /auth/* endpoints', function (): void {
    $user = User::factory()->create();
    $token = $user->createToken('api')->plainTextToken;
    $headers = ['Authorization' => 'Bearer '.$token];

    for ($i = 1; $i <= 10; $i++) {
        $this->patchJson('/api/v1/auth/role', ['active_role' => 'client'], $headers)->assertOk();
    }

    for ($i = 1; $i <= 10; $i++) {
        $this->patchJson('/api/v1/auth/locale', ['locale' => 'tg'], $headers)->assertOk();
    }

    // Общий счётчик на пользователя: 21-й запрос уже 429.
    $this->patchJson('/api/v1/auth/fcm-token', ['fcm_token' => 'x'], $headers)
        ->assertStatus(429);
});

it('counts the limit per user, not globally', function (): void {
    $first = User::factory()->create();
    $firstToken = $first->createToken('api')->plainTextToken;

    $second = User::factory()->create();
    $secondToken = $second->createToken('api')->plainTextToken;

    for ($i = 1; $i <= 20; $i++) {
        $this->patchJson('/api/v1/auth/role', ['active_role' => 'client'], [
            'Authorization' => 'Bearer '.$firstToken,
        ])->assertOk();
    }

    $this->patchJson('/api/v1/auth/role', ['active_role' => 'client'], [
        'Authorization' => 'Bearer '.$firstToken,
    ])->assertStatus(429);

    // Сброс кэша guard между запросами в одном тесте: иначе sanctum-guard
    // остался бы с пользователем первого запроса.
    $this->app['auth']->forgetGuards();

    // Второй пользователь свой лимит не исчерпал.
    $this->patchJson('/api/v1/auth/role', ['active_role' => 'client'], [
        'Authorization' => 'Bearer '.$secondToken,
    ])->assertOk();
});
