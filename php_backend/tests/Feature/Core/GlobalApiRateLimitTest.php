<?php

declare(strict_types=1);

use App\Modules\Auth\Models\User;
use Laravel\Sanctum\Sanctum;

/*
| B-H6: глобальный лимит API. Лимитер 'api' зарегистрирован в
| AppServiceProvider::boot() и висит на всей группе 'api' (bootstrap/app.php,
| $middleware->throttleApi()). Ключ счёта — id пользователя, для гостя — IP.
|
| Лимит читается из config('profi.rate_limits.api_per_minute') в момент запроса,
| поэтому тест переопределяет конфиг и не зависит от боевого дефолта.
*/

it('throttles the whole api group with the global api limiter', function (): void {
    config(['profi.rate_limits.api_per_minute' => 3]);

    $user = User::factory()->create();
    Sanctum::actingAs($user);

    for ($i = 0; $i < 3; $i++) {
        $this->getJson('/api/v1/catalog/categories')->assertOk();
    }

    $this->getJson('/api/v1/catalog/categories')->assertStatus(429);
});

it('buckets real-token users separately on a public route from the same ip', function (): void {
    config(['profi.rate_limits.api_per_minute' => 2]);

    $userA = User::factory()->create();
    $userB = User::factory()->create();
    $tokenA = $userA->createToken('test')->plainTextToken;
    $tokenB = $userB->createToken('test')->plainTextToken;

    // Один и тот же IP для обоих — дефолтный REMOTE_ADDR тестового запроса.
    $this->withHeaders(['Authorization' => 'Bearer '.$tokenA])
        ->getJson('/api/v1/catalog/categories')->assertOk();
    $this->withHeaders(['Authorization' => 'Bearer '.$tokenA])
        ->getJson('/api/v1/catalog/categories')->assertOk();
    $this->withHeaders(['Authorization' => 'Bearer '.$tokenA])
        ->getJson('/api/v1/catalog/categories')->assertStatus(429);

    // Бакет B отдельный (по пользователю, не по IP) — всё ещё 200 с того же IP.
    // Guard-кэш ресетим: в проде каждый запрос — свежий процесс приложения,
    // а в тесте приложение одно на оба запроса.
    $this->app['auth']->forgetGuards();
    $this->withHeaders(['Authorization' => 'Bearer '.$tokenB])
        ->getJson('/api/v1/catalog/categories')->assertOk();
});

it('counts the global api limiter per guest ip', function (): void {
    config(['profi.rate_limits.api_per_minute' => 2]);

    $this->getJson('/api/v1/catalog/categories', ['X-Forwarded-For' => '198.51.100.42'])->assertOk();
    $this->getJson('/api/v1/catalog/categories', ['X-Forwarded-For' => '198.51.100.42'])->assertOk();
    $this->getJson('/api/v1/catalog/categories', ['X-Forwarded-For' => '198.51.100.42'])->assertStatus(429);

    // Другой IP не затронут.
    $this->getJson('/api/v1/catalog/categories', ['X-Forwarded-For' => '198.51.100.43'])->assertOk();
});
