<?php

declare(strict_types=1);

// Маршруты модуля Reviews (wave-2, агент H).
// Загружаются ReviewsServiceProvider с префиксом api/v1 и middleware 'api'.

use App\Modules\Reviews\Http\Controllers\ReportController;
use App\Modules\Reviews\Http\Controllers\ReviewController;
use Illuminate\Support\Facades\Route;

Route::middleware('auth:sanctum')->group(function (): void {
    Route::post('/orders/{order}/reviews', [ReviewController::class, 'store']);
});

// Жалоба доступна и гостю (AGENTS.md п.8, требования ревью сторов).
Route::post('/reports', [ReportController::class, 'store'])->middleware('throttle:reports');

// Публичные отзывы мастера (Guest Mode).
Route::get('/specialists/{userId}/reviews', [ReviewController::class, 'index']);
