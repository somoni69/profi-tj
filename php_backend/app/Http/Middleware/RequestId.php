<?php

declare(strict_types=1);

namespace App\Http\Middleware;

use Closure;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Log;
use Illuminate\Support\Str;
use Symfony\Component\HttpFoundation\Response;

/**
 * Идентификатор запроса (заголовок X-Request-Id).
 *
 * Клиент может прислать свой id — тогда он пробрасывается в ответ без
 * изменений, и пользователь называет его в поддержке, а мы ищем по нему
 * запрос в логах. Валидный клиентский id: 8–64 символа [A-Za-z0-9._:-]
 * (тот же набор, что у Idempotency-Key). Невалидный (пробелы, кириллица,
 * слишком длинный) — заменяется на новый UUID v7: мусорный заголовок не
 * должен попасть в логи и в ответ.
 *
 * Один id на весь запрос: он кладётся в атрибут запроса (в т.ч. в 5xx-ответ
 * через обработчик исключений), в контекст логов и в заголовок ответа.
 */
class RequestId
{
    /** Имя атрибута запроса, в котором лежит id. */
    public const ATTRIBUTE = 'request_id';

    /** Заголовок с идентификатором запроса. */
    public const HEADER = 'X-Request-Id';

    /** Допустимые символы клиентского id: тот же набор, что у Idempotency-Key. */
    private const CLIENT_ID_PATTERN = '/^[A-Za-z0-9._:-]{8,64}$/';

    public function handle(Request $request, Closure $next): Response
    {
        $id = $this->resolveId($request);

        $request->attributes->set(self::ATTRIBUTE, $id);

        // Контекст логов: все записи запроса несут один id — по нему запрос
        // находится и в логах, и в ответе пользователю.
        Log::withContext(['request_id' => $id]);

        $response = $next($request);

        $response->headers->set(self::HEADER, $id);

        return $response;
    }

    /**
     * Клиентский id — если валиден, иначе новый UUID v7.
     */
    private function resolveId(Request $request): string
    {
        // Middleware может быть навешен и глобально, и на группу маршрутов:
        // второй проход переиспользует уже выданный id, а не меняет его.
        $existing = $request->attributes->get(self::ATTRIBUTE);

        if (is_string($existing) && $existing !== '') {
            return $existing;
        }

        $clientId = $request->header(self::HEADER);

        if (is_string($clientId) && preg_match(self::CLIENT_ID_PATTERN, $clientId) === 1) {
            return $clientId;
        }

        return (string) Str::uuid7();
    }
}
