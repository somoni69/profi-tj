<?php

declare(strict_types=1);

namespace App\Http\Middleware;

use Closure;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

/**
 * Доступ в JSON-админку: только admin и moderator.
 * Запись (block, KYC, отмена заказа, решение жалобы) — только admin.
 */
class EnsurePanelRole
{
    public function handle(Request $request, Closure $next, string $mode = 'read'): Response
    {
        $user = $request->user();

        $token = $user?->currentAccessToken();

        if ($user === null || $user->role?->canAccessPanel() !== true || $token === null || ! $token->can('panel')) {
            abort(403, 'Нет доступа в админку.');
        }

        if ($mode === 'write' && ! $user->isAdmin()) {
            abort(403, 'Недостаточно прав.');
        }

        return $next($request);
    }
}
