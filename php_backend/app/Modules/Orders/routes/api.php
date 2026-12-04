<?php

declare(strict_types=1);

// Маршруты модуля Orders.
// Загружаются OrdersServiceProvider с префиксом api/v1 и middleware 'api'.

use App\Modules\Orders\Http\Controllers\OrderActionController;
use App\Modules\Orders\Http\Controllers\OrderBidController;
use App\Modules\Orders\Http\Controllers\OrderController;
use Illuminate\Support\Facades\Route;

Route::middleware('auth:sanctum')->group(function (): void {
    // Статические сегменты раньше {order}.
    Route::post('orders', [OrderController::class, 'store'])->middleware('throttle:orders');
    Route::get('orders/my', [OrderController::class, 'my']);
    Route::get('orders/feed', [OrderController::class, 'feed']);

    Route::get('orders/{order}', [OrderController::class, 'show']);

    Route::post('orders/{order}/bids', [OrderBidController::class, 'store']);
    Route::get('orders/{order}/bids', [OrderBidController::class, 'index']);
    // GET /bids больше не меняет статус: отметка «просмотрено» — отдельный POST.
    Route::post('orders/{order}/bids/viewed', [OrderBidController::class, 'markViewed']);
    Route::get('bids/my', [OrderBidController::class, 'my']);

    Route::post('orders/{order}/choose', [OrderActionController::class, 'choose']);
    Route::post('orders/{order}/open-contact', [OrderActionController::class, 'openContact']);
    Route::post('orders/{order}/complete', [OrderActionController::class, 'complete']);
    Route::post('orders/{order}/cancel', [OrderActionController::class, 'cancel']);
});