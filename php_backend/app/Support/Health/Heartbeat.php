<?php

declare(strict_types=1);

namespace App\Support\Health;

use Illuminate\Support\Facades\Cache;

/**
 * Отметки «я жив» фоновых процессов. Воркер и планировщик не открывают HTTP,
 * поэтому об их остановке больше узнать неоткуда: API продолжает отвечать, а
 * коды входа, возвраты и уведомления стоят.
 */
final class Heartbeat
{
    public const SCHEDULER = 'scheduler';

    public const WORKER = 'worker';

    /** Отметка ставится раз в минуту: пять пропусков подряд — процесс стоит. */
    private const STALE_AFTER_SECONDS = 300;

    public static function beat(string $process): void
    {
        Cache::put(self::key($process), now()->getTimestamp(), 3600);
    }

    public static function isFresh(string $process): bool
    {
        $last = (int) Cache::get(self::key($process), 0);

        return now()->getTimestamp() - $last <= self::STALE_AFTER_SECONDS;
    }

    private static function key(string $process): string
    {
        return "heartbeat:{$process}";
    }
}
