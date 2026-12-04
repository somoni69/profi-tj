<?php

declare(strict_types=1);

// Маршруты модуля Chat (wave-2, агент H).
// Загружаются ChatServiceProvider с префиксом api/v1 и middleware 'api'.

use App\Modules\Chat\Http\Controllers\ChatController;
use Illuminate\Support\Facades\Route;

Route::middleware('auth:sanctum')->group(function (): void {
    Route::get('/chats', [ChatController::class, 'index']);
    Route::get('/chats/{chat}/messages', [ChatController::class, 'messages']);
    Route::post('/chats/{chat}/messages', [ChatController::class, 'storeMessage'])
        ->middleware('throttle:chat-messages');
});
