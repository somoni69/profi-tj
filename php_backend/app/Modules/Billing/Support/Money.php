<?php

declare(strict_types=1);

namespace App\Modules\Billing\Support;

/**
 * Деньги TJS — точная арифметика в целых копейках (без float-ошибок).
 * В API и БД суммы — строки decimal(10,2): "5.00".
 */
final class Money
{
    /**
     * "5.00" / 5 / 5.0 → 500 (целые копейки). Отрицательные суммы допустимы.
     */
    public static function toCents(string|int|float $value): int
    {
        return (int) round(((float) $value) * 100);
    }

    /**
     * 500 → "5.00", -300 → "-3.00".
     */
    public static function format(int $cents): string
    {
        $sign = $cents < 0 ? '-' : '';
        $abs = abs($cents);

        return sprintf('%s%d.%02d', $sign, intdiv($abs, 100), $abs % 100);
    }

    /**
     * Сравнение двух денежных строк с точностью до копейки.
     */
    public static function equals(string|int|float $a, string|int|float $b): bool
    {
        return self::toCents($a) === self::toCents($b);
    }
}