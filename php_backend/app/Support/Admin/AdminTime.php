<?php

declare(strict_types=1);

namespace App\Support\Admin;

use Carbon\CarbonImmutable;
use Carbon\CarbonInterface;

/**
 * Время операторов. В БД и в приложении всё в UTC, но «сегодня», даты
 * в списках и фильтр журнала считаются по часам Таджикистана.
 */
final class AdminTime
{
    public static function zone(): string
    {
        return (string) config('profi.admin_timezone', 'Asia/Dushanbe');
    }

    /**
     * Границы сегодняшнего дня в UTC: [начало, начало следующего дня).
     *
     * @return array{0: CarbonImmutable, 1: CarbonImmutable}
     */
    public static function today(): array
    {
        $start = now(self::zone())->toImmutable()->startOfDay();

        return [$start->utc(), $start->addDay()->utc()];
    }

    public static function date(?CarbonInterface $moment): ?string
    {
        return $moment?->toImmutable()->setTimezone(self::zone())->toDateString();
    }

    public static function iso(?CarbonInterface $moment): ?string
    {
        return $moment?->toImmutable()->setTimezone(self::zone())->toIso8601String();
    }

    /**
     * Граница фильтра в UTC. Дата без времени — весь день: «по 27.12»
     * включает записи до конца 27-го.
     */
    public static function bound(string $value, bool $endOfDay = false): CarbonImmutable
    {
        $moment = CarbonImmutable::parse($value, self::zone());

        if ($endOfDay && preg_match('/^\d{4}-\d{2}-\d{2}$/', trim($value)) === 1) {
            $moment = $moment->endOfDay();
        }

        return $moment->utc();
    }
}
