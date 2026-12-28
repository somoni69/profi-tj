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

        // Мастеров одобряют и админ, и модератор.
        Route::get('masters', [AdminSearchController::class, 'masters']);
        Route::post('masters/{user}/approve', [AdminDeskController::class, 'approveMaster'])->whereUuid('user');
        Route::post('masters/{user}/decline', [AdminDeskController::class, 'declineMaster'])->whereUuid('user');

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
            Route::get('purchases', [AdminSearchController::class, 'purchases']);
            Route::post('purchases/{purchase}/paid', [AdminDeskController::class, 'payPurchase'])->whereUuid('purchase');
            Route::post('purchases/{purchase}/reject', [AdminDeskController::class, 'rejectPurchase'])->whereUuid('purchase');
            Route::post('reports/{report}/hide-review', [AdminDeskController::class, 'hideReview'])->whereUuid('report');

            // whereUuid: не-UUID в параметре → 404 до похода в БД. На PostgreSQL
            // сравнение uuid-колонки с невалидной строкой даёт SQLSTATE 22P02 (500).
            Route::post('users/{user}/block', [AdminDeskController::class, 'block'])->whereUuid('user');
            Route::post('users/{user}/unblock', [AdminDeskController::class, 'unblock'])->whereUuid('user');
            Route::patch('categories/{category}', [AdminDeskController::class, 'toggleCategory'])->whereUuid('category');
            Route::post('orders/{order}/cancel', [AdminDeskController::class, 'cancelOrder'])->whereUuid('order');
            Route::post('verifications/{user}/approve', [AdminDeskController::class, 'approveKyc'])->whereUuid('user');
            Route::post('verifications/{user}/reject', [AdminDeskController::class, 'rejectKyc'])->whereUuid('user');
            Route::post('reports/{report}/resolve', [AdminDeskController::class, 'resolveReport'])->whereUuid('report');
            Route::post('reports/{report}/dismiss', [AdminDeskController::class, 'dismissReport'])->whereUuid('report');
            Route::post('leads/{lead}/contacted', [AdminDeskController::class, 'contactLead'])->whereUuid('lead');
            Route::post('requests/{clientRequest}/contacted', [AdminDeskController::class, 'contactRequest'])->whereUuid('clientRequest');
        });
    });
});
