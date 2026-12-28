<?php

declare(strict_types=1);

namespace App\Modules\Notifications;

use App\Modules\Auth\Events\AccountDeleted;
use App\Modules\Notifications\Console\PruneNotificationsCommand;
use App\Modules\Notifications\Listeners\DeleteNotificationsOnAccountDeleted;
use App\Modules\Notifications\Services\EloquentNotificationFeed;
use App\Support\Contracts\NotificationFeed;
use Illuminate\Console\Scheduling\Schedule;
use Illuminate\Support\Facades\Event;
use Illuminate\Support\Facades\Route;
use Illuminate\Support\ServiceProvider;

/**
 * Провайдер модуля Notifications: лента событий в приложении.
 * Пишут в неё другие модули — через контракт NotificationFeed.
 */
class NotificationsServiceProvider extends ServiceProvider
{
    public function register(): void
    {
        $this->app->bind(NotificationFeed::class, EloquentNotificationFeed::class);
    }

    public function boot(): void
    {
        Event::listen(AccountDeleted::class, DeleteNotificationsOnAccountDeleted::class);

        Route::middleware('api')
            ->prefix('api/v1')
            ->group(__DIR__.'/routes/api.php');

        if ($this->app->runningInConsole()) {
            $this->commands([PruneNotificationsCommand::class]);

            $this->callAfterResolving(Schedule::class, function (Schedule $schedule): void {
                // Блокировка на 30 минут, а не на сутки по умолчанию: если деплой убьёт
                // планировщик посреди команды, она вернётся в расписание в тот же час.
                $schedule->command('notifications:prune')
                    ->daily()
                    ->withoutOverlapping(30);
            });
        }
    }
}
