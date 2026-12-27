<?php

declare(strict_types=1);

namespace App\Modules\Notifications\Console;

use App\Modules\Notifications\Models\UserNotification;
use Illuminate\Console\Command;

/**
 * Чистка ленты. Срок: --days, иначе config('profi.notifications.retention_days').
 */
class PruneNotificationsCommand extends Command
{
    protected $signature = 'notifications:prune
        {--days= : Сколько дней хранить записи (по умолчанию — из config)}';

    protected $description = 'Удалить старые записи ленты уведомлений';

    public function handle(): int
    {
        $days = (int) ($this->option('days') ?? config('profi.notifications.retention_days', 90));

        if ($days < 1) {
            $days = 90;
        }

        $deleted = UserNotification::query()
            ->where('created_at', '<', now()->subDays($days))
            ->delete();

        $this->info("Лента уведомлений: удалено {$deleted} строк (старше {$days} дн.).");

        return self::SUCCESS;
    }
}
