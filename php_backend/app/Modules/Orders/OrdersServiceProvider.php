<?php

declare(strict_types=1);

namespace App\Modules\Orders;

use App\Modules\Auth\Events\AccountDeleted;
use App\Modules\Orders\Contracts\CompletedOrderLookup;
use App\Modules\Orders\Contracts\RefundExpiredBids;
use App\Modules\Orders\Events\OrderPublished;
use App\Modules\Orders\Jobs\MatchSpecialistsJob;
use App\Modules\Orders\Listeners\AnonymizeOrdersOnAccountDeleted;
use App\Modules\Orders\Services\EloquentCompletedOrderLookup;
use App\Modules\Orders\Services\Push\FcmPushNotifier;
use App\Modules\Orders\Services\Push\LogPushNotifier;
use App\Modules\Orders\Services\RefundExpiredBidsAction;
use App\Support\Contracts\PushNotifierInterface;
use Illuminate\Cache\RateLimiting\Limit;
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
 * AccountDeleted (Auth): заказы не удаляются — обезличиваются listener'ом
 * (адрес/координаты → null, фото удаляются); имя клиента анонимизировано
 * на уровне users, OrderCard/OrderResource дают fallback при отсутствии relation.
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

        $this->app->bind(RefundExpiredBids::class, RefundExpiredBidsAction::class);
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

        Event::listen(OrderPublished::class, function (OrderPublished $event): void {
            MatchSpecialistsJob::dispatch($event->order);
        });

        Event::listen(AccountDeleted::class, AnonymizeOrdersOnAccountDeleted::class);
    }
}
