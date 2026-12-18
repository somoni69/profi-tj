<?php

declare(strict_types=1);

// Маршруты модуля Verification (wave-2, агент H).
// Загружаются VerificationServiceProvider с префиксом api/v1 и middleware 'api'.

use App\Modules\Verification\Http\Controllers\VerificationController;
use Illuminate\Support\Facades\Route;

Route::middleware('auth:sanctum')->group(function (): void {
    Route::post('/verification/passport', [VerificationController::class, 'store'])
        ->middleware('throttle:verification-upload');
    Route::get('/verification/status', [VerificationController::class, 'status']);
});
