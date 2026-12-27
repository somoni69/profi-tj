<?php

use App\Http\Middleware\EnsureUserIsActive;
use App\Http\Middleware\RequestId;
use App\Http\Middleware\ResolveSanctumUser;
use App\Http\Middleware\SecurityHeaders;
use App\Http\Middleware\SetApiLocale;
use App\Http\Middleware\TrustedSiteClient;
use Illuminate\Database\Eloquent\ModelNotFoundException;
use Illuminate\Foundation\Application;
use Illuminate\Foundation\Configuration\Exceptions;
use Illuminate\Foundation\Configuration\Middleware;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Log;
use Illuminate\Support\Str;
use Symfony\Component\HttpFoundation\Response;
use Symfony\Component\HttpKernel\Exception\NotFoundHttpException;

return Application::configure(basePath: dirname(__DIR__))
    ->withRouting(
        web: __DIR__.'/../routes/web.php',
        api: __DIR__.'/../routes/api.php',
        apiPrefix: 'api/v1',
        commands: __DIR__.'/../routes/console.php',
        health: '/up',
    )
    ->withMiddleware(function (Middleware $middleware): void {
        // Доверяем прокси Railway: он терминирует HTTPS и шлёт HTTP в контейнер.
        // В Laravel 12 '*' = доверять адресу, который непосредственно открыл
        // соединение (REMOTE_ADDR), а НЕ вся цепочка X-Forwarded-For:
        // Laravel сам превращает '*' в [REMOTE_ADDR] (TrustProxies), и Symfony
        // вырезает доверенный хоп из цепочки, беря первый НЕдоверенный
        // элемент. Поэтому клиент, подмешавший свой адрес в начало XFF, не
        // подменяет IP для лимитов: адрес, который подписал крайний прокси,
        // остаётся настоящим. Проверено тестом
        // tests/Feature/Core/ClientIpResolutionTest.php.
        // Без этой строки $request->secure() остаётся false, cookie сессии Filament
        // и подписанные URL Livewire (загрузка файлов) расходятся со схемой — 419/403.
        // Тот же доверенный hop нужен лендингу: иначе rate-limit лидов считался бы
        // на один IP веб-сервера Next.
        // ВАЖНО: подмена XFF всё ещё возможна, если запрос идёт МИМО прокси
        // (прямой доступ к контейнеру) — тогда цепочки от прокси нет и
        // XFF-адрес становится адресом клиента. На Railway внешнего доступа
        // к контейнеру нет, а прямые обращения закрыты сетью платформы.
        $middleware->trustProxies(at: '*');

        // Глобальный лимит API (аудит B-H6): группа 'api' получает
        // 'throttle:api' + SubstituteBindings. Сам лимитер 'api' зарегистрирован
        // в AppServiceProvider::boot() — в Laravel 12 дефолтного лимитера
        // 'api' больше нет (RouteServiceProvider выпилен из скелета).
        $middleware->throttleApi();

        // Маршрута с именем 'login' нет: без этого гость на защищённом API без
        // Accept: application/json получал 500 вместо 401.
        $middleware->redirectGuestsTo(
            fn (Request $request): ?string => $request->is('api/*') ? null : '/admin/login'
        );

        $middleware->prependToGroup('api', SetApiLocale::class);
        $middleware->prependToGroup('api', ResolveSanctumUser::class);
        // IP гостя от сервера сайта — до 'throttle:api', иначе лимит уже
        // посчитан по адресу Vercel.
        $middleware->prependToGroup('api', TrustedSiteClient::class);
        // RequestId — последним prepend'ом, чтобы оказаться первым в группе:
        // id должен попасть в контекст логов раньше остальных middleware.
        $middleware->prependToGroup('api', RequestId::class);
        $middleware->appendToGroup('api', EnsureUserIsActive::class);
        // Защитные заголовки — в конце группы: они дописываются к готовому
        // ответу и не трогают заголовки Laravel (Allow, Content-Type,
        // Retry-After, Idempotent-Replay).
        $middleware->appendToGroup('api', SecurityHeaders::class);

        // Тот же RequestId — глобально: id нужен каждому запросу, в том числе
        // упавшему вне группы 'api' (/health, админка), а контекст логов не
        // должен тащить id предыдущего запроса в долгоживущем Octane.
        $middleware->prepend(RequestId::class);
    })
    ->withExceptions(function (Exceptions $exceptions): void {
        // API всегда отвечает JSON, даже без заголовка Accept.
        $exceptions->shouldRenderJsonWhen(
            fn (Request $request, Throwable $e): bool => $request->is('api/*') || $request->expectsJson()
        );

        // 404 от route model binding не должен раскрывать имя класса модели.
        $exceptions->render(function (NotFoundHttpException $e, Request $request): ?JsonResponse {
            if (! $request->is('api/*') || ! $e->getPrevious() instanceof ModelNotFoundException) {
                return null;
            }

            return new JsonResponse(['message' => 'Не найдено.'], 404, [], JSON_UNESCAPED_UNICODE);
        });

        // Идентификатор запроса в 5xx-ответе: пользователь называет его в
        // поддержке, по нему запрос находится в логах. Формат ошибки прежний —
        // {"message", "errors"} + аддитивное поле request_id. Для 4xx поле не
        // добавляется, чтобы не шуметь.
        $exceptions->respond(function (Response $response, Throwable $e, Request $request): Response {
            $requestId = $request->attributes->get(RequestId::ATTRIBUTE);

            if (! is_string($requestId) || $requestId === '') {
                // Запрос упал мимо middleware — выдаём свой id.
                $requestId = (string) Str::uuid7();

                $request->attributes->set(RequestId::ATTRIBUTE, $requestId);

                Log::withContext(['request_id' => $requestId]);
            }

            // Заголовок — в любой ответ: при исключении middleware не успел
            // дописать его в тело ответа.
            if (! $response->headers->has(RequestId::HEADER)) {
                $response->headers->set(RequestId::HEADER, $requestId);
            }

            if ($response->getStatusCode() < 500) {
                return $response;
            }

            if (! str_contains((string) $response->headers->get('Content-Type'), 'application/json')) {
                return $response;
            }

            $payload = json_decode((string) $response->getContent(), true);

            if (! is_array($payload)) {
                return $response;
            }

            if (! isset($payload['message']) || $payload['message'] === '') {
                $payload['message'] = 'Внутренняя ошибка сервера.';
            }

            if (! array_key_exists('errors', $payload)) {
                $payload['errors'] = ['code' => 'internal_error'];
            }

            $payload['request_id'] = $requestId;

            return new JsonResponse(
                $payload,
                $response->getStatusCode(),
                $response->headers->all(),
                JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES | JSON_PRETTY_PRINT,
            );
        });
    })->create();
