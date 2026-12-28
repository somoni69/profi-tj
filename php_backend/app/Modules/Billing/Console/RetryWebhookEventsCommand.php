<?php

declare(strict_types=1);

namespace App\Modules\Billing\Console;

use App\Modules\Billing\Jobs\ProcessPaymentWebhookJob;
use App\Modules\Billing\Models\PaymentWebhookEvent;
use Illuminate\Console\Command;
use Illuminate\Support\Facades\Log;

/**
 * Повтор принятых, но не обработанных вебхуков оплаты.
 *
 * Провайдер уже получил 200 и сам не повторит. Если задача потерялась или
 * исчерпала попытки, деньги остались бы незачисленными.
 *
 * Повтор безопасен: ProcessPaymentWebhookJob пропускает обработанное событие,
 * а зачисление защищено ledger. Расхождения и дубли помечаются обработанными
 * (PaymentService::applyStoredWebhook), поэтому по кругу ходит только событие,
 * на котором задача падает, и не дольше срока хранения.
 */
class RetryWebhookEventsCommand extends Command
{
    /** Штатные попытки задачи укладываются в несколько минут. */
    private const STUCK_AFTER_MINUTES = 15;

    private const BATCH = 200;

    protected $signature = 'billing:retry-webhook-events';

    protected $description = 'Повторить обработку принятых, но не обработанных вебхуков оплаты';

    public function handle(): int
    {
        $days = (int) config('profi.records.webhook_event_retention_days', 30);

        if ($days < 1) {
            $days = 30;
        }

        // Случайный порядок: при выборке «сначала старые» пачка неисправимых
        // событий занимала бы весь лимит и не пускала остальные.
        $ids = PaymentWebhookEvent::query()
            ->whereNull('processed_at')
            ->where('created_at', '<=', now()->subMinutes(self::STUCK_AFTER_MINUTES))
            ->where('created_at', '>', now()->subDays($days))
            ->inRandomOrder()
            ->limit(self::BATCH)
            ->pluck('id');

        foreach ($ids as $id) {
            ProcessPaymentWebhookJob::dispatch($id);
        }

        if ($ids->isNotEmpty()) {
            Log::warning('payment.webhook_events_retried', ['count' => $ids->count()]);
        }

        $this->info("Вебхуки оплаты: повторно поставлено в очередь {$ids->count()}.");

        return self::SUCCESS;
    }
}
