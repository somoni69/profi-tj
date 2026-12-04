<?php

declare(strict_types=1);

namespace App\Filament\Support\Concerns;

use App\Enums\AdminRole;
use App\Filament\Support\AdminAccess;

/**
 * Гейт доступа к ресурсу админки по роли (долг M15).
 *
 * Ресурс объявляет минимальную роль:
 *   - AdminRole::Admin    — только админ (пользователи, финансы, KYC, каталог);
 *   - AdminRole::Moderator — админ и модератор (жалобы, заказы).
 *
 * canAccess() закрывает и навигацию, и страницу ресурса (Filament 3:
 * Filament\Resources\Pages\Concerns\CanAuthorizeResourceAccess → abort 403).
 */
trait RequiresAdminRole
{
    public static function canAccess(): bool
    {
        return AdminAccess::allows(static::requiredAdminRole());
    }

    public static function canViewAny(): bool
    {
        return static::canAccess();
    }

    /**
     * Минимальная роль для доступа к ресурсу.
     */
    abstract protected static function requiredAdminRole(): AdminRole;
}
