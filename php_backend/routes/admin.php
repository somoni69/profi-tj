<?php

declare(strict_types=1);

use App\Http\Controllers\Admin\AdminAuthController;
use App\Http\Controllers\Admin\AdminDeskController;
use App\Http\Middleware\EnsurePanelRole;
use Illuminate\Support\Facades\Route;

Route::prefix('admin')->group(function (): void {
    Route::post('otp', [AdminAuthController::class, 'send'])->middleware('throttle:otp-send');
    Route::post('verify', [AdminAuthController::class, 'verify'])->middleware('throttle:otp-verify');

    Route::middleware(['auth:sanctum', EnsurePanelRole::class])->group(function (): void {
        Route::get('me', [AdminAuthController::class, 'me']);
        Route::post('logout', [AdminAuthController::class, 'logout']);
        Route::get('desk', [AdminDeskController::class, 'show']);

        Route::middleware(EnsurePanelRole::class.':write')->group(function (): void {
            Route::post('users/{user}/block', [AdminDeskController::class, 'block']);
            Route::post('users/{user}/unblock', [AdminDeskController::class, 'unblock']);
            Route::patch('categories/{category}', [AdminDeskController::class, 'toggleCategory']);
            Route::post('orders/{order}/cancel', [AdminDeskController::class, 'cancelOrder']);
            Route::post('verifications/{verification}/approve', [AdminDeskController::class, 'approveKyc']);
            Route::post('verifications/{verification}/reject', [AdminDeskController::class, 'rejectKyc']);
            Route::post('reports/{report}/resolve', [AdminDeskController::class, 'resolveReport']);
            Route::post('reports/{report}/dismiss', [AdminDeskController::class, 'dismissReport']);
            Route::post('leads/{lead}/contacted', [AdminDeskController::class, 'contactLead']);
        });
    });
});
