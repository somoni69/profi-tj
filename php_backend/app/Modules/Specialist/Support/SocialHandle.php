<?php

declare(strict_types=1);

namespace App\Modules\Specialist\Support;

/**
 * Имя в Instagram или Telegram из того, что ввёл мастер: name, @name или
 * ссылка на профиль. Результат — только имя в нижнем регистре, null — не имя.
 */
final class SocialHandle
{
    public static function instagram(string $input): ?string
    {
        return self::parse($input, 'instagram\.com', '/^[a-z0-9._]{1,30}$/D');
    }

    public static function telegram(string $input): ?string
    {
        return self::parse($input, 't\.me', '/^[a-z][a-z0-9_]{4,31}$/D');
    }

    private static function parse(string $input, string $host, string $format): ?string
    {
        $value = strtolower(trim($input));

        if (preg_match('~^(?:https?://)?(?:www\.)?'.$host.'(?:/(.*))?$~sD', $value, $link) === 1) {
            // Хвост ссылки: ?igsh=…, #… и последний слэш к имени не относятся.
            // Адрес без имени даёт пустую строку, формат её не пропустит.
            $value = (string) preg_replace('~/?(?:[?#].*)?$~sD', '', $link[1] ?? '', 1);
        }

        $value = (string) preg_replace('/^@/', '', $value);

        return preg_match($format, $value) === 1 ? $value : null;
    }
}
