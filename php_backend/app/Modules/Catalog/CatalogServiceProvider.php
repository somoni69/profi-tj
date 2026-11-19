<?php

declare(strict_types=1);

namespace App\Modules\Catalog;

use Illuminate\Support\Facades\Route;
use Illuminate\Support\ServiceProvider;

/**
 * Скелет провайдера модуля Catalog (wave-1, агент A).
 *
 * Владелец модуля (wave-2) добавляет биндинги своих контрактов в register()
 * и маршруты в routes/api.php. Маршруты грузятся с префиксом api/v1
 * и middleware 'api'; auth:sanctum навешивается внутри routes/api.php.
 */
class CatalogServiceProvider extends ServiceProvider
{
    public function register(): void
    {
        // Пусто: wave-2 добавит биндинги контрактов модуля, например:
        // $this->app->bind(Contracts\SomeInterface::class, Services\SomeService::class);
    }

    public function boot(): void
    {
        Route::middleware('api')
            ->prefix('api/v1')
            ->group(__DIR__.'/routes/api.php');
    }
}
