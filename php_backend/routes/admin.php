<?php

declare(strict_types=1);

use App\Http\Controllers\Admin\AdminActionController;
use App\Http\Controllers\Admin\AdminAuthController;
use App\Http\Controllers\Admin\AdminDeskController;
use App\Http\Controllers\Admin\AdminSearchController;
use App\Http\Middleware\EnsurePanelRole;
use Illuminate\Support\Facades\Route;

Route::prefix('admin')->group(function (): void {
    Route::post('login', [AdminAuthController::class, 'login'])->middleware('throttle:otp-verify');
    Route::post('otp', [AdminAuthController::class, 'send'])->middleware('throttle:otp-send');
    Route::post('verify', [AdminAuthController::class, 'verify'])->middleware('throttle:otp-verify');

    Route::middleware(['auth:sanctum', EnsurePanelRole::class])->group(function (): void {
        Route::get('me', [AdminAuthController::class, 'me']);
        Route::post('logout', [AdminAuthController::class, 'logout']);
        Route::get('desk', [AdminDeskController::class, 'show']);
        Route::get('orders', [AdminSearchController::class, 'orders']);
        Route::get('reports', [AdminSearchController::class, 'reports']);

        // Журнал действий администраторов — только для роли admin: модератору
        // журнал закрыт (в контракте он пустой). Режим ':write' у
        // EnsurePanelRole — это как раз проверка «только admin», поэтому
        // маршрут-читалка висит на нём же, а не на общем read-режиме.
        Route::get('actions', [AdminActionController::class, 'index'])
            ->middleware(EnsurePanelRole::class.':write');

        Route::middleware(EnsurePanelRole::class.':write')->group(function (): void {
            Route::get('users', [AdminSearchController::class, 'users']);
            Route::get('verifications', [AdminSearchController::class, 'verifications']);
            Route::get('leads', [AdminSearchController::class, 'leads']);
            Route::get('requests', [AdminSearchController::class, 'requests']);
            Route::get('invoices', [AdminSearchController::class, 'invoices']);
            Route::get('ledger', [AdminSearchController::class, 'ledger']);

            // whereUuid: не-UUID в параметре → 404 до похода в БД. На PostgreSQL
            // сравнение uuid-колонки с невалидной строкой даёт SQLSTATE 22P02 (500).
            Route::post('users/{user}/block', [AdminDeskController::class, 'block'])->whereUuid('user');
            Route::post('users/{user}/unblock', [AdminDeskController::class, 'unblock'])->whereUuid('user');
            Route::patch('categories/{category}', [AdminDeskController::class, 'toggleCategory'])->whereUuid('category');
            Route::post('orders/{order}/cancel', [AdminDeskController::class, 'cancelOrder'])->whereUuid('order');
            Route::get('verifications/{verification}/photos', [AdminDeskController::class, 'kycPhotos'])->whereUuid('verification');
            Route::post('verifications/{verification}/approve', [AdminDeskController::class, 'approveKyc'])->whereUuid('verification');
            Route::post('verifications/{verification}/reject', [AdminDeskController::class, 'rejectKyc'])->whereUuid('verification');
            Route::post('reports/{report}/resolve', [AdminDeskController::class, 'resolveReport'])->whereUuid('report');
            Route::post('reports/{report}/dismiss', [AdminDeskController::class, 'dismissReport'])->whereUuid('report');
            Route::post('leads/{lead}/contacted', [AdminDeskController::class, 'contactLead'])->whereUuid('lead');
            Route::post('requests/{clientRequest}/contacted', [AdminDeskController::class, 'contactRequest'])->whereUuid('clientRequest');
        });
    });
});
