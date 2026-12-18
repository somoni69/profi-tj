<?php

declare(strict_types=1);

namespace App\Console\Commands;

use App\Modules\Orders\Models\PushDelivery;
use Illuminate\Console\Command;

/**
 * Очистка реестра доставок push. Записи нужны только для дедупликации
 * в окне ретраев, поэтому старые строки удаляются.
 *
 * Срок хранения: --days, иначе config('profi.push.delivery_retention_days', 30).
 * Команда идемпотентна — повторный запуск ничего не ломает.
 */
class PrunePushDeliveriesCommand extends Command
{
    protected $signature = 'push-deliveries:prune
        {--days= : Сколько дней хранить записи (по умолчанию — из config)}';

    protected $description = 'Удалить устаревшие записи реестра доставок push';

    public function handle(): int
    {
        $days = (int) ($this->option('days') ?? config('profi.push.delivery_retention_days', 30));

        if ($days < 1) {
            $days = 30;
        }

        $deleted = PushDelivery::query()
            ->where('created_at', '<', now()->subDays($days))
            ->delete();

        $this->info("Реестр доставок push: удалено {$deleted} строк (старше {$days} дн.).");

        return self::SUCCESS;
    }
}
