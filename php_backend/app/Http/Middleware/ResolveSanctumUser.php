<?php

declare(strict_types=1);

namespace App\Http\Middleware;

use Closure;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Auth;
use Symfony\Component\HttpFoundation\Response;

/**
 * На публичных маршрутах (без auth:sanctum) дефолтный guard — web, поэтому
 * $request->user() всегда null, даже с валидным Bearer-токеном. Из-за этого
 * публичные эндпоинты не видят авторизованного пользователя, а лимитеры,
 * стоящие до auth:sanctum, считают его гостем (бакет по IP).
 *
 * Резолвим sanctum-юзера при наличии заголовка Authorization и делаем его
 * дефолтным, чтобы $request->user() работал на всём маршруте. Битый или
 * просроченный токен — просто гость: никогда не бросаем исключений.
 */
class ResolveSanctumUser
{
    public function handle(Request $request, Closure $next): Response
    {
        try {
            $authorization = $request->header('Authorization');

            if (is_string($authorization) && str_starts_with($authorization, 'Bearer ')) {
                $user = $request->user('sanctum');

                if ($user !== null) {
                    Auth::shouldUse('sanctum');
                    $request->setUserResolver(fn (): mixed => $user);
                }
            }
        } catch (\Throwable) {
            // Битый/просроченный токен = гость, запрос продолжается как обычно.
        }

        return $next($request);
    }
}
