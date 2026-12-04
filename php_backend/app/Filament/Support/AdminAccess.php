<?php

declare(strict_types=1);

namespace App\Filament\Support;

use App\Enums\AdminRole;
use App\Modules\Auth\Models\User;

/**
 * Права в админ-панели по роли пользователя (долг M15 — роли в админке).
 *
 * admin     — полный доступ ко всем ресурсам и действиям;
 * moderator — только модерация (жалобы, заказы) на просмотр, без действий,
 *             без доступа к пользователям и финансам;
 * client/specialist — доступа в панель нет (User::canAccessPanel).
 *
 * Панель работает на дефолтном guard'е (config auth.defaults.guard = web),
 * поэтому здесь достаточно auth()->user(); Filament::auth() требует
 * установленной текущей панели и не годится для проверок вне HTTP-запроса.
 */
final class AdminAccess
{
    /**
     * Текущий пользователь панели (или null — гостя).
     */
    public static function user(): ?User
    {
        $user = auth()->user();

        return $user instanceof User ? $user : null;
    }

    /**
     * Роль текущего пользователя не ниже требуемой.
     */
    public static function allows(AdminRole $minimum): bool
    {
        $user = self::user();

        if ($user === null) {
            return false;
        }

        return $user->role?->atLeast($minimum) === true;
    }

    /**
     * Полный доступ (админ): ресурсы пользователей, финансов, все действия.
     */
    public static function isAdmin(): bool
    {
        return self::allows(AdminRole::Admin);
    }

    /**
     * Модератор: жалобы и заказы на просмотр.
     */
    public static function isModerator(): bool
    {
        return self::allows(AdminRole::Moderator);
    }
}
