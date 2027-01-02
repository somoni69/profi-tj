<?php

declare(strict_types=1);

namespace App\Modules\Orders;

use App\Modules\Auth\Events\AccountDeleted;
use App\Modules\Orders\Console\CancelStaleOrdersCommand;
use App\Modules\Orders\Console\PruneIdempotencyRecordsCommand;
use App\Modules\Orders\Contracts\CompletedOrderLookup;
use App\Modules\Orders\Events\OrderPublished;
use App\Modules\Orders\Jobs\MatchSpecialistsJob;
use App\Modules\Orders\Listeners\AnonymizeOrdersOnAccountDeleted;
use App\Modules\Orders\Services\EloquentCompletedOrderLookup;
use App\Modules\Orders\Services\Push\FcmPushNotifier;
use App\Modules\Orders\Services\Push\LogPushNotifier;
use App\Support\Contracts\PushNotifierInterface;
use Illuminate\Cache\RateLimiting\Limit;
use Illuminate\Console\Scheduling\Schedule;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Event;
use Illuminate\Support\Facades\RateLimiter;
use Illuminate\Support\Facades\Route;
use Illuminate\Support\ServiceProvider;

/**
 * Провайдер модуля Orders (wave-2, агент D).
 *
 * Биндинги: PushNotifierInterface (driver log|fcm из config/profi.php push).
 * Listeners: OrderPublished → MatchSpecialistsJob (гео-матчинг + push).
 * Анкету мастера создаёт модуль Specialist.
 *
 * AccountDeleted (Auth): заказы не удаляются. Адрес и фото стираются,
 * published/in_progress отменяются, текст отклика
 * удалённого мастера заменяется заглушкой. Title/description остаются.
 */
class OrdersServiceProvider extends ServiceProvider
{
    public function register(): void
    {
        $this->app->bind(PushNotifierInterface::class, function ($app): PushNotifierInterface {
            return config('profi.push.driver') === 'fcm'
                ? $app->make(FcmPushNotifier::class)
                : $app->make(LogPushNotifier::class);
        });

        $this->app->bind(CompletedOrderLookup::class, EloquentCompletedOrderLookup::class);
    }

    public function boot(): void
    {
        Route::middleware('api')
            ->prefix('api/v1')
            ->group(__DIR__.'/routes/api.php');

        // Лимит создания заказов: 10/мин на пользователя (IP для гостя).
        RateLimiter::for('orders', fn (Request $request): Limit => Limit::perMinute(
            (int) config('profi.rate_limits.orders_per_minute', 10)
        )->by($request->user()?->id ?: $request->ip()));

        // Лимит бесплатных откликов: 10/мин на пользователя (IP для гостя).
        RateLimiter::for('order-bids', fn (Request $request): Limit => Limit::perMinute(
            (int) config('profi.rate_limits.order_bids_per_minute', 10)
        )->by($request->user()?->id ?: $request->ip()));

        Event::listen(OrderPublished::class, function (OrderPublished $event): void {
            // afterCommit: джоба встаёт в очередь только после коммита
            // внешней транзакции. Создание заказа с Idempotency-Key идёт
            // внутри транзакции IdempotencyStore::once — без afterCommit
            // воркер мог бы забрать заказ до его коммита и упасть на
            // несуществующей модели.
            MatchSpecialistsJob::dispatch($event->order)->afterCommit();
        });

        Event::listen(AccountDeleted::class, AnonymizeOrdersOnAccountDeleted::class);

        if ($this->app->runningInConsole()) {
            $this->commands([
                PruneIdempotencyRecordsCommand::class,
                CancelStaleOrdersCommand::class,
            ]);

            $this->callAfterResolving(Schedule::class, function (Schedule $schedule): void {
                // Блокировка на 30 минут, а не на сутки по умолчанию: если деплой убьёт
                // планировщик посреди команды, она вернётся в расписание в тот же час.

                // Брошенные заказы закрываются сами.
                $schedule->command('orders:cancel-stale')
                    ->hourly()
                    ->withoutOverlapping(30);

                // Записи идемпотентности — по сроку хранения (ежедневно):
                // без чистки таблица растёт на каждый денежный POST.
                $schedule->command('orders:prune-idempotency-records')
                    ->daily()
                    ->withoutOverlapping(30);
            });
        }
    }
}
