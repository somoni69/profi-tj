<?php

declare(strict_types=1);

// Маршруты модуля Billing (префикс api/v1 и middleware 'api' — из провайдера).

use App\Modules\Billing\Http\Controllers\PaymentWebhookController;
use App\Modules\Billing\Http\Controllers\TopupController;
use App\Modules\Billing\Http\Controllers\WalletController;
use Illuminate\Support\Facades\Route;

Route::middleware('auth:sanctum')->group(function (): void {
    Route::get('wallet', [WalletController::class, 'show'])->name('billing.wallet.show');
    Route::post('wallet/topup', [TopupController::class, 'store'])
        ->middleware('throttle:wallet-topup')
        ->name('billing.wallet.topup');
});

// Public: безопасность через HMAC-подпись X-Signature (см. PaymentService).
Route::post('webhooks/payments/{provider}', PaymentWebhookController::class)
    ->middleware('throttle:webhooks')
    ->name('billing.webhooks.payments');
