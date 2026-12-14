<?php

declare(strict_types=1);

namespace App\Http\Middleware;

use App\Enums\UserStatus;
use App\Modules\Auth\Exceptions\AccountBlockedException;
use Closure;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

/**
 * Заблокированный/удалённый пользователь не должен сохранять доступ к API
 * по ранее выданному Sanctum-токену (аудит C6). Резолвит guard sanctum
 * самостоятельно, поэтому работает независимо от порядка route-middleware.
 */
class EnsureUserIsActive
{
    public function handle(Request $request, Closure $next): Response
    {
        $route = $request->route();

        // Проверяем только маршруты с auth middleware: на публичных
        // эндпоинтах старый токен не должен мешать (например, повторная
        // регистрация после удаления аккаунта).
        $requiresAuth = $route !== null
            && collect($route->gatherMiddleware())
                ->contains(fn (mixed $middleware): bool => is_string($middleware) && str_starts_with($middleware, 'auth:'));

        if ($requiresAuth) {
            $user = $request->user('sanctum');

            if ($user !== null && $user->status !== UserStatus::Active) {
                throw new AccountBlockedException;
            }
        }

        return $next($request);
    }
}
