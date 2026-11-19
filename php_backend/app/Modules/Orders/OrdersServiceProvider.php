<?php

declare(strict_types=1);

namespace App\Modules\Orders;

use App\Modules\Auth\Events\SpecialistActivated;
use App\Modules\Orders\Events\OrderPublished;
use App\Modules\Orders\Jobs\MatchSpecialistsJob;
use App\Modules\Orders\Listeners\CreateSpecialistProfile;
use App\Modules\Orders\Services\Push\FcmPushNotifier;
use App\Modules\Orders\Services\Push\LogPushNotifier;
use App\Support\Contracts\PushNotifierInterface;
use Illuminate\Support\Facades\Event;
use Illuminate\Support\Facades\Route;
use Illuminate\Support\ServiceProvider;

/**
 * Провайдер модуля Orders (wave-2, агент D).
 *
 * Биндинги: PushNotifierInterface (driver log|fcm из config/profi.php push).
 * Listeners: OrderPublished → MatchSpecialistsJob (гео-матчинг + push),
 * SpecialistActivated (Auth) → CreateSpecialistProfile.
 *
 * AccountDeleted (Auth): заказы НЕ удаляются и не правятся — обезличивание
 * клиента выполняет Auth (name/phone → «Удалённый аккаунт»/null, softDelete);
 * OrderCard/OrderResource отдают fallback-имя при отсутствии client relation.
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
    }

    public function boot(): void
    {
        Route::middleware('api')
            ->prefix('api/v1')
            ->group(__DIR__.'/routes/api.php');

        Event::listen(OrderPublished::class, function (OrderPublished $event): void {
            MatchSpecialistsJob::dispatch($event->order);
        });

        Event::listen(SpecialistActivated::class, CreateSpecialistProfile::class);
    }
}