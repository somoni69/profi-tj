<?php

declare(strict_types=1);

// Маршруты модуля Billing (префикс api/v1 и middleware 'api' — из провайдера).

use App\Modules\Billing\Http\Controllers\PurchaseController;
use Illuminate\Support\Facades\Route;

Route::get('plans', [PurchaseController::class, 'plans']);

Route::middleware('auth:sanctum')->group(function (): void {
    Route::get('purchases', [PurchaseController::class, 'index']);
    Route::post('purchases', [PurchaseController::class, 'store'])->middleware('throttle:purchases');
});
