<?php

declare(strict_types=1);

// Маршруты модуля Orders.
// Загружаются OrdersServiceProvider с префиксом api/v1 и middleware 'api'.

use App\Modules\Orders\Http\Controllers\ClientRequestController;
use App\Modules\Orders\Http\Controllers\OrderActionController;
use App\Modules\Orders\Http\Controllers\OrderBidController;
use App\Modules\Orders\Http\Controllers\OrderController;
use Illuminate\Support\Facades\Route;

// Public (Guest Mode): заявка заказчика с сайта, лимиты — в контроллере.
Route::post('requests', [ClientRequestController::class, 'store']);

Route::middleware('auth:sanctum')->group(function (): void {
    // Статические сегменты раньше {order}.
    Route::post('orders', [OrderController::class, 'store'])->middleware('throttle:orders');
    Route::get('orders/my', [OrderController::class, 'my']);
    Route::get('orders/feed', [OrderController::class, 'feed']);

    // whereUuid: не-UUID в {order} даёт на PostgreSQL SQLSTATE 22P02 → 500.
    // Ограничение маршрута отсекает такой сегмент до БД и отдаёт 404.
    Route::get('orders/{order}', [OrderController::class, 'show'])->whereUuid('order');

    Route::post('orders/{order}/bids', [OrderBidController::class, 'store'])
        ->whereUuid('order')
        ->middleware('throttle:order-bids');
    Route::get('orders/{order}/bids', [OrderBidController::class, 'index'])->whereUuid('order');
    // GET /bids больше не меняет статус: отметка «просмотрено» — отдельный POST.
    Route::post('orders/{order}/bids/viewed', [OrderBidController::class, 'markViewed'])->whereUuid('order');
    Route::get('bids/my', [OrderBidController::class, 'my']);

    Route::post('orders/{order}/choose', [OrderActionController::class, 'choose'])->whereUuid('order');
    Route::post('orders/{order}/open-contact', [OrderActionController::class, 'openContact'])->whereUuid('order');
    Route::post('orders/{order}/complete', [OrderActionController::class, 'complete'])->whereUuid('order');
    Route::post('orders/{order}/cancel', [OrderActionController::class, 'cancel'])->whereUuid('order');
});
