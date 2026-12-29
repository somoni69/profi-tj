<?php

declare(strict_types=1);

namespace App\Modules\Billing;

use App\Modules\Auth\Events\AccountDeleted;
use App\Modules\Billing\Console\PruneWebhookEventsCommand;
use App\Modules\Billing\Contracts\ResponseLedgerInterface;
use App\Modules\Billing\Listeners\RejectPurchasesOnAccountDeleted;
use App\Modules\Billing\Services\ResponseLedger;
use Illuminate\Cache\RateLimiting\Limit;
use Illuminate\Console\Scheduling\Schedule;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Event;
use Illuminate\Support\Facades\RateLimiter;
use Illuminate\Support\Facades\Route;
use Illuminate\Support\ServiceProvider;

/**
 * Модуль Billing: заявки на оплату, пакеты откликов и тариф компании.
 */
class BillingServiceProvider extends ServiceProvider
{
    public function register(): void
    {
        $this->app->bind(ResponseLedgerInterface::class, ResponseLedger::class);
    }

    public function boot(): void
    {
        Event::listen(AccountDeleted::class, RejectPurchasesOnAccountDeleted::class);

        RateLimiter::for('purchases', fn (Request $request): Limit => Limit::perMinute(10)
            ->by($request->user()?->id ?: $request->ip()));

        Route::middleware('api')
            ->prefix('api/v1')
            ->group(__DIR__.'/routes/api.php');

        if ($this->app->runningInConsole()) {
            $this->commands([PruneWebhookEventsCommand::class]);

            $this->callAfterResolving(Schedule::class, function (Schedule $schedule): void {
                $schedule->command('billing:prune-webhook-events')
                    ->daily()
                    ->withoutOverlapping(30);
            });
        }
    }
}
