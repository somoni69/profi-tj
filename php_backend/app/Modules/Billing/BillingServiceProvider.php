<?php

declare(strict_types=1);

namespace App\Modules\Billing;

use App\Modules\Auth\Events\AccountDeleted;
use App\Modules\Billing\Console\AuditWalletsCommand;
use App\Modules\Billing\Console\PruneWebhookEventsCommand;
use App\Modules\Billing\Console\PruneWebhookQuarantineCommand;
use App\Modules\Billing\Console\ReconcilePendingInvoicesCommand;
use App\Modules\Billing\Console\RefundExpiredBidsCommand;
use App\Modules\Billing\Contracts\WalletServiceInterface;
use App\Modules\Billing\Listeners\CloseWalletOnAccountDeleted;
use App\Modules\Billing\Services\Payments\PaymentProviderRegistry;
use App\Modules\Billing\Services\WalletService;
use Illuminate\Cache\RateLimiting\Limit;
use Illuminate\Console\Scheduling\Schedule;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Event;
use Illuminate\Support\Facades\RateLimiter;
use Illuminate\Support\Facades\Route;
use Illuminate\Support\ServiceProvider;

/**
 * Провайдер модуля Billing (wave-2, агент C).
 *
 * Биндинги: WalletServiceInterface → WalletService (ledger),
 * PaymentProviderRegistry (адаптеры эквайринга).
 * Крон возврата откликов и очистки карантина вебхуков — hourly
 * (Laravel 12: callAfterResolving(Schedule)).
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

        // Лимиты запросов (аудит B-H6). Значения — из config('profi.rate_limits'),
        // читаются в момент запроса, поэтому лимит настраивается без правки кода.
        RateLimiter::for('wallet-topup', fn (Request $request): Limit => Limit::perMinute(
            (int) config('profi.rate_limits.wallet_topup_per_minute', 10)
        )->by($request->user()?->id ?: $request->ip()));

        RateLimiter::for('webhooks', fn (Request $request): Limit => Limit::perMinute(
            (int) config('profi.rate_limits.webhooks_per_minute', 30)
        )->by($request->ip()));

        Route::middleware('api')
            ->prefix('api/v1')
            ->group(__DIR__.'/routes/api.php');

        if ($this->app->runningInConsole()) {
            $this->commands([
                RefundExpiredBidsCommand::class,
                ReconcilePendingInvoicesCommand::class,
                PruneWebhookQuarantineCommand::class,
                PruneWebhookEventsCommand::class,
                AuditWalletsCommand::class,
            ]);

            $this->callAfterResolving(Schedule::class, function (Schedule $schedule): void {
                $schedule->command('billing:refund-expired-bids')
                    ->hourly()
                    ->withoutOverlapping();

                $schedule->command('billing:reconcile-pending-invoices')
                    ->hourly()
                    ->withoutOverlapping();

                // Очистка карантина вебхуков: TTL + лимит строк (B-L3).
                $schedule->command('billing:prune-webhook-quarantine')
                    ->hourly()
                    ->withoutOverlapping();

                // События вебхуков — по сроку хранения (ежедневно): без чистки
                // таблица растёт бесконечно. Повтор старого вебхука безопасен:
                // зачисление защищено уникальным индексом ledger.
                $schedule->command('billing:prune-webhook-events')
                    ->daily()
                    ->withoutOverlapping();

                // Сверка балансов с ledger: расхождение видно в логе на
                // следующий день, а не после жалобы мастера.
                $schedule->command('billing:audit-wallets')
                    ->daily()
                    ->withoutOverlapping();
            });
        }
    }
}
