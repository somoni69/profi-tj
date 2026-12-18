<?php

declare(strict_types=1);

namespace App\Modules\Orders\Console;

use App\Modules\Orders\Models\IdempotencyRecord;
use Illuminate\Console\Command;

/**
 * Чистка записей идемпотентности.
 *
 * Каждый денежный/создающий POST с Idempotency-Key оставляет строку с телом
 * ответа: они нужны, чтобы повтор с тем же ключом вернул тот же результат.
 * Бессрочно эти строки растут (одна на каждый отклик, пополнение, заказ), а
 * повтор ключа после истечения окна всё равно не случается — клиент генерирует
 * новый ключ на каждое действие.
 *
 * Срок хранения — config('profi.records.idempotency_retention_days'),
 * по умолчанию 30 дней. Команда идемпотентна — повторный запуск ничего не ломает.
 */
class PruneIdempotencyRecordsCommand extends Command
{
    protected $signature = 'orders:prune-idempotency-records
        {--days= : Сколько дней хранить записи (по умолчанию — из config)}';

    protected $description = 'Удалить устаревшие записи реестра идемпотентности';

    public function handle(): int
    {
        $days = (int) ($this->option('days') ?? config('profi.records.idempotency_retention_days', 30));

        if ($days < 1) {
            $days = 30;
        }

        $deleted = IdempotencyRecord::query()
            ->where('created_at', '<', now()->subDays($days))
            ->delete();

        $this->info("Записи идемпотентности: удалено {$deleted} строк (старше {$days} дн.).");

        return self::SUCCESS;
    }
}
