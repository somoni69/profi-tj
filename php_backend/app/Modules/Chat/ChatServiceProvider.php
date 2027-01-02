<?php

declare(strict_types=1);

namespace App\Modules\Chat;

use App\Modules\Auth\Events\AccountDeleted;
use App\Modules\Chat\Listeners\AnonymizeMessagesOnAccountDeleted;
use Illuminate\Cache\RateLimiting\Limit;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Event;
use Illuminate\Support\Facades\RateLimiter;
use Illuminate\Support\Facades\Route;
use Illuminate\Support\ServiceProvider;

/**
 * Провайдер модуля Chat.
 *
 * Маршруты грузятся с префиксом api/v1 и middleware 'api';
 * auth:sanctum навешивается внутри routes/api.php.
 */
class ChatServiceProvider extends ServiceProvider
{
    public function register(): void
    {
        $this->app->bind(
            Contracts\ChatServiceInterface::class,
            Services\ChatService::class,
        );
    }

    public function boot(): void
    {
        Event::listen(AccountDeleted::class, AnonymizeMessagesOnAccountDeleted::class);

        // Лимит открытия прямых чатов: 10/мин на пользователя (IP для гостя).
        RateLimiter::for('chat-open', fn (Request $request): Limit => Limit::perMinute(
            (int) config('profi.rate_limits.chat_open_per_minute', 10)
        )->by($request->user()?->id ?: $request->ip()));

        // Лимит отправки сообщений: 20/мин на пользователя (IP для гостя).
        RateLimiter::for('chat-messages', fn (Request $request): Limit => Limit::perMinute(
            (int) config('profi.rate_limits.chat_messages_per_minute', 20)
        )->by($request->user()?->id ?: $request->ip()));

        Route::middleware('api')
            ->prefix('api/v1')
            ->group(__DIR__.'/routes/api.php');
    }
}
