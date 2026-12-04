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

it('counts the global api limiter per guest ip', function (): void {
    config(['profi.rate_limits.api_per_minute' => 2]);

    $this->getJson('/api/v1/catalog/categories', ['X-Forwarded-For' => '198.51.100.42'])->assertOk();
    $this->getJson('/api/v1/catalog/categories', ['X-Forwarded-For' => '198.51.100.42'])->assertOk();
    $this->getJson('/api/v1/catalog/categories', ['X-Forwarded-For' => '198.51.100.42'])->assertStatus(429);

    // Другой IP не затронут.
    $this->getJson('/api/v1/catalog/categories', ['X-Forwarded-For' => '198.51.100.43'])->assertOk();
});
