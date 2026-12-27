<?php

declare(strict_types=1);

namespace App\Modules\Catalog;

use App\Modules\Catalog\Console\ExportCatalogCommand;
use App\Modules\Catalog\Contracts\CatalogReader;
use App\Modules\Catalog\Http\Controllers\CatalogController;
use App\Modules\Catalog\Models\Category;
use App\Modules\Catalog\Models\City;
use App\Modules\Catalog\Models\District;
use App\Modules\Catalog\Services\EloquentCatalogReader;
use Illuminate\Support\Facades\Cache;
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
        $this->app->bind(CatalogReader::class, EloquentCatalogReader::class);
    }

    public function boot(): void
    {
        if ($this->app->runningInConsole()) {
            $this->commands([ExportCatalogCommand::class]);
        }

        // Инвалидация кэша каталога при правке в админке (аудит L4):
        // иначе изменения видны только через 5 минут.
        $forget = function (): void {
            Cache::forget(CatalogController::CATEGORIES_CACHE_KEY);
            Cache::forget(CatalogController::CITIES_CACHE_KEY);
        };
        Category::saved($forget);
        Category::deleted($forget);
        City::saved($forget);
        City::deleted($forget);
        // Районы входят в ответ /catalog/cities.
        District::saved($forget);
        District::deleted($forget);

        Route::middleware('api')
            ->prefix('api/v1')
            ->group(__DIR__.'/routes/api.php');
    }
}
