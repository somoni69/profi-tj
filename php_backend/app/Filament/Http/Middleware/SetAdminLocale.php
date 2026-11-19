<?php

declare(strict_types=1);

namespace App\Filament\Http\Middleware;

use Closure;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

/**
 * Локаль админ-панели — ru (бренд Profi TJ, модераторы в РТ).
 * config/app.php владеет core-агент, поэтому локаль ставится middleware панели.
 */
class SetAdminLocale
{
    public function handle(Request $request, Closure $next): Response
    {
        app()->setLocale('ru');

        return $next($request);
    }
}
