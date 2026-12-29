<?php

declare(strict_types=1);

namespace App\Modules\Billing\Console;

use Illuminate\Console\Command;
use Illuminate\Database\Query\Builder;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

/**
 * Чистка архива платёжных вебхуков. Новых строк нет, но в старых лежат сырые
 * тела запросов: в них могут быть персональные данные.
 *
 * События удаляются только обработанные (processed_at): необработанное — это
 * принятая, но не зачисленная оплата, его разбирают вручную. Кошельки, операции
 * и счета команда не трогает.
 */
class PruneWebhookEventsCommand extends Command
{
    private const BATCH = 500;

    protected $signature = 'billing:prune-webhook-events';

    protected $description = 'Удалить устаревшие тела платёжных вебхуков';

    public function handle(): int
    {
        $days = max(1, (int) config('profi.records.webhook_event_retention_days', 30));
        $hours = max(1, (int) config('profi.records.webhook_quarantine_ttl_hours', 168));

        $events = $this->prune('payment_webhook_events', fn (Builder $rows): Builder => $rows
            ->whereNotNull('processed_at')
            ->where('created_at', '<', now()->subDays($days)));
        $quarantined = $this->prune('payment_webhook_quarantines', fn (Builder $rows): Builder => $rows
            ->where('created_at', '<', now()->subHours($hours)));

        $this->info("Вебхуки: удалено событий {$events} (старше {$days} дн.), карантина {$quarantined} (старше {$hours} ч).");

        return self::SUCCESS;
    }

    /**
     * @param  callable(Builder): Builder  $outdated
     */
    private function prune(string $table, callable $outdated): int
    {
        if (! Schema::hasTable($table)) {
            return 0;
        }

        $total = 0;

        do {
            $ids = $outdated(DB::table($table))->limit(self::BATCH)->pluck('id');
            $total += DB::table($table)->whereIn('id', $ids)->delete();
        } while ($ids->count() === self::BATCH);

        return $total;
    }
}
