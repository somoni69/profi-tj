<?php

declare(strict_types=1);

namespace App\Modules\Billing;

use App\Modules\Auth\Events\AccountDeleted;
use App\Modules\Billing\Console\ReconcilePendingInvoicesCommand;
use App\Modules\Billing\Console\RefundExpiredBidsCommand;
use App\Modules\Billing\Contracts\WalletServiceInterface;
use App\Modules\Billing\Listeners\CloseWalletOnAccountDeleted;
use App\Modules\Billing\Services\Payments\PaymentProviderRegistry;
use App\Modules\Billing\Services\WalletService;
use Illuminate\Console\Scheduling\Schedule;
use Illuminate\Support\Facades\Event;
use Illuminate\Support\Facades\Route;
use Illuminate\Support\ServiceProvider;

/**
 * Провайдер модуля Billing (wave-2, агент C).
 *
 * Биндинги: WalletServiceInterface → WalletService (ledger),
 * PaymentProviderRegistry (адаптеры эквайринга).
 * Крон возврата откликов — hourly (Laravel 12: callAfterResolving(Schedule)).
 */
class BillingServiceProvider extends ServiceProvider
{
    public function register(): void
    {
        $this->app->bind(WalletServiceInterface::class, WalletService::class);
        $this->app->singleton(PaymentProviderRegistry::class);
    }

    public function boot(): void
    {
        Event::listen(AccountDeleted::class, CloseWalletOnAccountDeleted::class);

        Route::middleware('api')
            ->prefix('api/v1')
            ->group(__DIR__.'/routes/api.php');

        if ($this->app->runningInConsole()) {
            $this->commands([
                RefundExpiredBidsCommand::class,
                ReconcilePendingInvoicesCommand::class,
            ]);

            $this->callAfterResolving(Schedule::class, function (Schedule $schedule): void {
                $schedule->command('billing:refund-expired-bids')
                    ->hourly()
                    ->withoutOverlapping();

                $schedule->command('billing:reconcile-pending-invoices')
                    ->hourly()
                    ->withoutOverlapping();
            });
        }
    }
}
