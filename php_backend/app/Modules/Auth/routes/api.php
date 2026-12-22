<?php

declare(strict_types=1);

// Маршруты модуля Auth (префикс api/v1, middleware 'api' — из провайдера).

use App\Modules\Auth\Http\Controllers\AccountController;
use App\Modules\Auth\Http\Controllers\AuthController;
use Illuminate\Support\Facades\Route;

Route::prefix('auth')->group(function (): void {
    // Public (Guest Mode).
    Route::post('send-otp', [AuthController::class, 'sendOtp'])
        ->middleware('throttle:otp-send')
        ->name('auth.send-otp');
    Route::post('verify-otp', [AuthController::class, 'verifyOtp'])
        ->middleware('throttle:otp-verify')
        ->name('auth.verify-otp');

    Route::middleware('auth:sanctum')->group(function (): void {
        Route::get('me', [AccountController::class, 'me'])->name('auth.me');

        // PATCH-эндпоинты профиля — под лимитом auth-update (аудит B-L7):
        // 20 запросов в минуту на пользователя.
        Route::patch('role', [AccountController::class, 'updateRole'])
            ->middleware('throttle:auth-update')
            ->name('auth.role');
        Route::patch('profile', [AccountController::class, 'updateProfile'])
            ->middleware('throttle:auth-update')
            ->name('auth.profile');
        Route::patch('fcm-token', [AccountController::class, 'updateFcmToken'])
            ->middleware('throttle:auth-update')
            ->name('auth.fcm-token');
        Route::patch('locale', [AccountController::class, 'updateLocale'])
            ->middleware('throttle:auth-update')
            ->name('auth.locale');

        Route::post('logout', [AccountController::class, 'logout'])->name('auth.logout');
        Route::delete('account', [AccountController::class, 'destroy'])->name('auth.account.delete');
    });
});
