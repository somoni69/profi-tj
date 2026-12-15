<?php

use App\Http\Middleware\EnsureUserIsActive;
use App\Http\Middleware\ResolveSanctumUser;
use App\Http\Middleware\SetApiLocale;
use Illuminate\Foundation\Application;
use Illuminate\Foundation\Configuration\Exceptions;
use Illuminate\Foundation\Configuration\Middleware;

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
        // соединение (REMOTE_ADDR), а НЕ вся цепочка X-Forwarded-For.
        // При этом Symfony всё равно разбирает цепочку X-Forwarded-For и берёт
        // последний недоверенный элемент как client IP — то есть IP клиента из
        // XFF учитывается (это нужно для rate-limit по IP и для $request->ip()).
        // Без этой строки $request->secure() остаётся false, cookie сессии Filament
        // и подписанные URL Livewire (загрузка файлов) расходятся со схемой — 419/403.
        // Тот же доверенный hop нужен лендингу: иначе rate-limit лидов считался бы
        // на один IP веб-сервера Next.
        // ВАЖНО: X-Forwarded-For приходит от клиента, поэтому IP-счётчики лимитов
        // спуфить можно — лимиты OTP дополнительно дублируются по номеру телефона.
        $middleware->trustProxies(at: '*');

        // Глобальный лимит API (аудит B-H6): группа 'api' получает
        // 'throttle:api' + SubstituteBindings. Сам лимитер 'api' зарегистрирован
        // в AppServiceProvider::boot() — в Laravel 12 дефолтного лимитера
        // 'api' больше нет (RouteServiceProvider выпилен из скелета).
        $middleware->throttleApi();

        $middleware->prependToGroup('api', SetApiLocale::class);
        $middleware->prependToGroup('api', ResolveSanctumUser::class);
        $middleware->appendToGroup('api', EnsureUserIsActive::class);
    })
    ->withExceptions(function (Exceptions $exceptions): void {
        //
    })->create();
