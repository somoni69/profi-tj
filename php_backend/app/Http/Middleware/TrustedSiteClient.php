<?php

declare(strict_types=1);

namespace App\Http\Middleware;

use Closure;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

/**
 * Запросы серверов сайта и панели (Next на Vercel).
 *
 * Они ходят в API сами, поэтому край прокси подписывает адрес Vercel, и все
 * гости сайта делили бы один лимит по IP. С общим секретом SITE_API_KEY
 * сервер сайта называет IP гостя сам, и лимиты считаются по нему.
 *
 * Без ключа или с неверным ключом заголовки не значат ничего: назвать чужой
 * IP снаружи нельзя.
 */
class TrustedSiteClient
{
    public const KEY_HEADER = 'X-Profi-Site-Key';

    public const IP_HEADER = 'X-Profi-Client-Ip';

    /** Атрибут запроса: сервер сайта пришёл сам, без гостя (сборка страниц). */
    public const SERVER_ATTRIBUTE = 'profi.site_server';

    public function handle(Request $request, Closure $next): Response
    {
        if ($this->hasValidKey($request)) {
            $ip = $request->header(self::IP_HEADER);

            if (is_string($ip) && filter_var($ip, FILTER_VALIDATE_IP) !== false) {
                // Меняем только цепочку адресов: протокол и доверие к прокси
                // остаются от настоящего соединения.
                $request->headers->set('X-Forwarded-For', $ip);
            } else {
                $request->attributes->set(self::SERVER_ATTRIBUTE, true);
            }
        }

        return $next($request);
    }

    private function hasValidKey(Request $request): bool
    {
        $expected = config('profi.site.api_key');
        $given = $request->header(self::KEY_HEADER);

        return is_string($expected) && $expected !== ''
            && is_string($given) && hash_equals($expected, $given);
    }
}
