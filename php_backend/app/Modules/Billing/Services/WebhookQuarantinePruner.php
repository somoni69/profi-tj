<?php

declare(strict_types=1);

namespace App\Modules\Billing\Services;

use App\Modules\Billing\Models\WebhookQuarantine;

/**
 * Очистка карантина платёжных вебхуков (B-L3): таблица не должна расти
 * бесконечно.
 *
 *  - TTL: записи старше N часов считаются протухшими и удаляются;
 *  - лимит строк: при превышении N удаляются самые старые.
 *
 * Обе операции идемпотентны: повторный запуск удаляет только то, что ещё
 * не удалено. Значения берутся из config('profi.payments.*') с дефолтами
 * в коде, поэтому модуль работает и без правок config/profi.php.
 */
class WebhookQuarantinePruner
{
    /** TTL по умолчанию — 7 суток (168 ч). */
    public const DEFAULT_TTL_HOURS = 168;

    /** Максимальное число строк карантина по умолчанию. */
    public const DEFAULT_MAX_ROWS = 1000;

    /**
     * TTL карантина, часов. Значение ≤ 0 отключает удаление по TTL.
     */
    public function ttlHours(): int
    {
        return (int) config('profi.payments.webhook_quarantine_ttl_hours', self::DEFAULT_TTL_HOURS);
    }

    /**
     * Максимум строк карантина. Значение ≤ 0 отключает лимит по числу строк.
     */
    public function maxRows(): int
    {
        return (int) config('profi.payments.webhook_quarantine_max_rows', self::DEFAULT_MAX_ROWS);
    }

    /**
     * Удалить протухшие записи и лишние (самые старые) строки.
     *
     * @return int число удалённых строк
     */
    public function prune(): int
    {
        $deleted = 0;
        $ttl = $this->ttlHours();

        if ($ttl > 0) {
            $deleted += (int) WebhookQuarantine::query()
                ->where('created_at', '<', now()->subHours($ttl))
                ->delete();
        }

        $max = $this->maxRows();

        if ($max > 0) {
            $total = (int) WebhookQuarantine::query()->count();

            if ($total > $max) {
                $excess = $total - $max;

                $ids = WebhookQuarantine::query()
                    ->orderBy('created_at')
                    ->orderBy('id')
                    ->limit($excess)
                    ->pluck('id');

                $deleted += (int) WebhookQuarantine::query()
                    ->whereIn('id', $ids)
                    ->delete();
            }
        }

        return $deleted;
    }
}
