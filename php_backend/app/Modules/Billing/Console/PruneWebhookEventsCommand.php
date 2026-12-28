<?php

declare(strict_types=1);

namespace App\Modules\Billing\Console;

use App\Modules\Billing\Models\PaymentWebhookEvent;
use Illuminate\Console\Command;

/**
 * Чистка событий платёжных вебхуков.
 *
 * Таблица payment_webhook_events держит защиту от повторной обработки одного
 * и того же вебхука (UNIQUE(provider, body_hash)). Повтор после истечения окна
 * безопасен: зачисление защищено самим ledger — уникальный индекс
 * (user_id, type, reference_type, reference_id, balance_type) не даёт
 * зачислить дважды, а статус инвойса меняется только из допустимого перехода.
 *
 * Необработанные события (processed_at IS NULL) не удаляются: это принятая, но
 * не зачисленная оплата, и её тело нужно для разбора.
 *
 * Срок хранения — config('profi.records.webhook_event_retention_days'),
 * по умолчанию 30 дней. Команда идемпотентна.
 */
class PruneWebhookEventsCommand extends Command
{
    protected $signature = 'billing:prune-webhook-events
        {--days= : Сколько дней хранить события (по умолчанию — из config)}';

    protected $description = 'Удалить устаревшие обработанные события платёжных вебхуков';

    public function handle(): int
    {
        $days = (int) ($this->option('days') ?? config('profi.records.webhook_event_retention_days', 30));

        if ($days < 1) {
            $days = 30;
        }

        $deleted = PaymentWebhookEvent::query()
            ->whereNotNull('processed_at')
            ->where('created_at', '<', now()->subDays($days))
            ->delete();

        $this->info("События вебхуков: удалено {$deleted} строк (старше {$days} дн.).");

        return self::SUCCESS;
    }
}
