<?php

declare(strict_types=1);

// Маршруты модуля Chat (wave-2, агент H).
// Загружаются ChatServiceProvider с префиксом api/v1 и middleware 'api'.

use App\Modules\Chat\Http\Controllers\ChatController;
use Illuminate\Support\Facades\Route;

Route::middleware('auth:sanctum')->group(function (): void {
    Route::get('/chats', [ChatController::class, 'index']);
    Route::post('/chats', [ChatController::class, 'open'])
        ->middleware('throttle:chat-open');
    // whereUuid: не-UUID в {chat} → 404 до похода в БД (на PostgreSQL
    // сравнение uuid-колонки с невалидной строкой даёт SQLSTATE 22P02 → 500).
    Route::get('/chats/{chat}/messages', [ChatController::class, 'messages'])->whereUuid('chat');
    Route::post('/chats/{chat}/messages', [ChatController::class, 'storeMessage'])
        ->whereUuid('chat')
        ->middleware('throttle:chat-messages');
});
