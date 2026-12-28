<?php

declare(strict_types=1);

// Маршруты модуля Specialist.
// Загружаются SpecialistServiceProvider с префиксом api/v1 и middleware 'api'.

use App\Modules\Specialist\Http\Controllers\MasterLeadController;
use App\Modules\Specialist\Http\Controllers\SpecialistController;
use App\Modules\Specialist\Http\Controllers\SpecialistPortfolioController;
use App\Modules\Specialist\Http\Controllers\SpecialistProfileController;
use App\Modules\Specialist\Http\Controllers\SpecialistServiceController;
use App\Modules\Specialist\Http\Controllers\SpecialistSocialsController;
use Illuminate\Support\Facades\Route;

// Public (Guest Mode): витрина мастеров и предрегистрация с лендинга.
Route::get('specialists', [SpecialistController::class, 'index']);
Route::get('specialists/{userId}', [SpecialistController::class, 'show']);
Route::post('leads', [MasterLeadController::class, 'store']);

// Своя анкета (auth specialist).
Route::middleware('auth:sanctum')->group(function (): void {
    Route::get('specialist/profile', [SpecialistProfileController::class, 'show']);
    Route::put('specialist/profile', [SpecialistProfileController::class, 'update']);

    Route::middleware('throttle:specialist-socials')->group(function (): void {
        Route::get('specialist/socials', [SpecialistSocialsController::class, 'show']);
        Route::put('specialist/socials', [SpecialistSocialsController::class, 'update']);
    });

    Route::post('specialist/services', [SpecialistServiceController::class, 'store']);
    Route::delete('specialist/services/{id}', [SpecialistServiceController::class, 'destroy']);

    Route::post('specialist/portfolio', [SpecialistPortfolioController::class, 'store'])
        ->middleware('throttle:portfolio-upload');
    Route::delete('specialist/portfolio/{id}', [SpecialistPortfolioController::class, 'destroy']);
});
