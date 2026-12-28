<?php

declare(strict_types=1);

namespace App\Modules\Billing\Console;

use App\Modules\Billing\Services\WebhookQuarantinePruner;
use Illuminate\Console\Command;

/**
 * Очистка карантина платёжных вебхуков (B-L3): TTL + лимит строк.
 * Команда идемпотентна — повторный запуск ничего не ломает.
 */
class PruneWebhookQuarantineCommand extends Command
{
    protected $signature = 'billing:prune-webhook-quarantine';

    protected $description = 'Удалить протухшие и лишние строки карантина платёжных вебхуков';

    public function handle(WebhookQuarantinePruner $pruner): int
    {
        $deleted = $pruner->prune();

        $this->info("Карантин вебхуков: удалено {$deleted} строк (TTL {$pruner->ttlHours()} ч, максимум {$pruner->maxRows()} расхождений и {$pruner->maxPendingRows()} зависших инвойсов).");

        return self::SUCCESS;
    }
}
