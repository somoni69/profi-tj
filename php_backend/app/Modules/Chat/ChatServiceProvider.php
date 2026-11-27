<?php

declare(strict_types=1);

namespace App\Modules\Chat;

use App\Modules\Auth\Events\AccountDeleted;
use App\Modules\Chat\Listeners\AnonymizeMessagesOnAccountDeleted;
use Illuminate\Support\Facades\Event;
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

        Route::middleware('api')
            ->prefix('api/v1')
            ->group(__DIR__.'/routes/api.php');
    }
}
