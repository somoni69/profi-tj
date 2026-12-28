<?php

declare(strict_types=1);

namespace App\Modules\Billing\Services;

use App\Modules\Billing\Models\WebhookQuarantine;
use Illuminate\Database\Eloquent\Builder;

/**
 * Очистка карантина платёжных вебхуков (B-L3): таблица не должна расти
 * бесконечно.
 *
 *  - TTL: записи старше N часов считаются протухшими и удаляются;
 *  - лимит строк: при превышении N удаляются самые старые. Отметки о брошенных
 *    пополнениях (pending_timeout) считаются отдельно от настоящих расхождений:
 *    их много, и в общем лимите они вытесняли бы платежи для ручной сверки.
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

    /** Максимальное число отметок pending_timeout по умолчанию. */
    public const DEFAULT_MAX_PENDING_ROWS = 1000;

    /**
     * TTL карантина, часов. Значение ≤ 0 отключает удаление по TTL.
     */
    public function ttlHours(): int
    {
        return (int) config('profi.payments.webhook_quarantine_ttl_hours', self::DEFAULT_TTL_HOURS);
    }

    /**
     * Максимум строк с расхождениями платежей. Значение ≤ 0 отключает лимит по числу строк.
     */
    public function maxRows(): int
    {
        return (int) config('profi.payments.webhook_quarantine_max_rows', self::DEFAULT_MAX_ROWS);
    }

    /**
     * Максимум отметок pending_timeout. Значение ≤ 0 отключает лимит.
     */
    public function maxPendingRows(): int
    {
        return (int) config('profi.payments.webhook_quarantine_max_pending_rows', self::DEFAULT_MAX_PENDING_ROWS);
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

        $deleted += $this->evictOldest(
            WebhookQuarantine::query()->where('reason', '!=', WebhookQuarantine::REASON_PENDING_TIMEOUT),
            $this->maxRows(),
        );

        $deleted += $this->evictOldest(
            WebhookQuarantine::query()->where('reason', WebhookQuarantine::REASON_PENDING_TIMEOUT),
            $this->maxPendingRows(),
        );

        return $deleted;
    }

    /**
     * Оставить в выборке не больше $max самых новых строк.
     *
     * @param  Builder<WebhookQuarantine>  $rows
     */
    private function evictOldest(Builder $rows, int $max): int
    {
        if ($max <= 0) {
            return 0;
        }

        $excess = $rows->clone()->count() - $max;

        if ($excess <= 0) {
            return 0;
        }

        $ids = $rows->clone()
            ->orderBy('created_at')
            ->orderBy('id')
            ->limit($excess)
            ->pluck('id');

        return (int) WebhookQuarantine::query()->whereIn('id', $ids)->delete();
    }
}
