<?php

declare(strict_types=1);

namespace App\Http\Middleware;

use Closure;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

/**
 * Защитные заголовки для API.
 *
 * Набор сознательно узкий: он не ломает CORS и не перетирает заголовки,
 * которые ставит сам Laravel (Allow, Content-Type, Retry-After,
 * Idempotent-Replay) — поэтому новые заголовки только добавляются.
 */
class SecurityHeaders
{
    public function handle(Request $request, Closure $next): Response
    {
        $response = $next($request);

        $response->headers->set('X-Content-Type-Options', 'nosniff');
        $response->headers->set('Referrer-Policy', 'no-referrer');
        $response->headers->set('X-Frame-Options', 'DENY');
        $response->headers->set('Permissions-Policy', 'camera=(), microphone=(), geolocation=()');

        // HSTS — только для secure-запроса. Иначе браузер закеширует
        // обязательный HTTPS для localhost и для http-запросов за прокси,
        // где TLS terminates (Railway/Caddy).
        if ($request->isSecure()) {
            $response->headers->set('Strict-Transport-Security', 'max-age=31536000; includeSubDomains');
        }

        return $response;
    }
}
