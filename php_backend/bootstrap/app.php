<?php

use App\Http\Middleware\EnsureUserIsActive;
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
        // Доверяем только IP, который непосредственно открыл соединение
        // (в Laravel 12 '*' = REMOTE_ADDR, не вся цепочка X-Forwarded-For).
        // Это балансировщик Railway: он терминирует HTTPS и шлёт HTTP в контейнер.
        // Без этой строки $request->secure() остаётся false, cookie сессии Filament
        // и подписанные URL Livewire (загрузка файлов) расходятся со схемой — 419/403.
        // Тот же доверенный hop нужен лендингу: иначе rate-limit лидов считался бы
        // на один IP веб-сервера Next.
        $middleware->trustProxies(at: '*');

        $middleware->appendToGroup('api', EnsureUserIsActive::class);
    })
    ->withExceptions(function (Exceptions $exceptions): void {
        //
    })->create();
