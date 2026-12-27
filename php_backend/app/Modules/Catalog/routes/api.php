<?php

declare(strict_types=1);

// Маршруты модуля Catalog (public, Guest Mode).
// Загружаются CatalogServiceProvider с префиксом api/v1 и middleware 'api'.

use App\Modules\Catalog\Http\Controllers\CatalogController;
use Illuminate\Support\Facades\Route;

// Каталог публичный и меняется редко: клиент держит ответ минуту, дальше
// перепроверяет по ETag и получает 304 без тела.
Route::middleware('cache.headers:public;max_age=60;etag')->group(function (): void {
    Route::get('catalog/categories', [CatalogController::class, 'categories']);
    Route::get('catalog/cities', [CatalogController::class, 'cities']);
});
