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
     * Строки парсятся точно (без float): третий знак округляется half-up,
     * одинаково для "1.005" → 101 и "1.015" → 102 (аудит L2).
     */
    public static function toCents(string|int|float $value): int
    {
        if (is_int($value)) {
            return $value * 100;
        }

        $str = is_float($value) ? sprintf('%.6F', $value) : trim((string) $value);

        if (preg_match('/^(-?)(\d+)(?:\.(\d+))?$/', $str, $m) === 1) {
            $sign = $m[1] === '-' ? -1 : 1;
            $frac = $m[3] ?? '';
            $cents = ((int) $m[2]) * 100 + (int) str_pad(substr($frac, 0, 2), 2, '0');

            if ((int) ($frac[2] ?? '0') >= 5) {
                $cents++;
            }

            return $sign * $cents;
        }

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
