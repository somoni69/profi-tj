<?php

declare(strict_types=1);

// Маршруты модуля Catalog (public, Guest Mode).
// Загружаются CatalogServiceProvider с префиксом api/v1 и middleware 'api'.

use App\Modules\Catalog\Http\Controllers\CatalogController;
use Illuminate\Support\Facades\Route;

Route::get('catalog/categories', [CatalogController::class, 'categories']);
Route::get('catalog/cities', [CatalogController::class, 'cities']);
