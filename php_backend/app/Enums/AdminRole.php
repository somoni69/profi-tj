<?php

declare(strict_types=1);

namespace App\Enums;

/**
 * Платформенная роль пользователя (долг M15 — роли в админ-панели).
 *
 * В отличие от UserRole (активная роль «заказчик/мастер» внутри приложения),
 * AdminRole описывает права в админ-панели:
 *   client     — заказчик, доступа в панель нет;
 *   specialist — обычный мастер, доступа в панель нет;
 *   moderator  — модератор: просмотр очереди жалоб и заказов, без действий;
 *   admin      — полный доступ.
 *
 * Хранится в users.role (миграция 2026_12_04_000002). users.is_admin
 * остаётся совместимой колонкой-флагом и вычисляется из роли
 * (User::isAdmin()), поэтому старый флаг и новая роль не расходятся.
 */
enum AdminRole: string
{
    case Client = 'client';
    case Specialist = 'specialist';
    case Moderator = 'moderator';
    case Admin = 'admin';

    /**
     * Ранг роли для сравнения «не ниже требуемой».
     * client/specialist — обычные пользователи приложения (в панель не пускаем).
     */
    public function rank(): int
    {
        return match ($this) {
            self::Client => 1,
            self::Specialist => 2,
            self::Moderator => 3,
            self::Admin => 4,
        };
    }

    public function isAdmin(): bool
    {
        return $this === self::Admin;
    }

    public function isModerator(): bool
    {
        return $this === self::Moderator;
    }

    /**
     * Доступ в админ-панель: админ и модератор.
     * Мастер (specialist) — обычный пользователь, в панель не попадает.
     */
    public function canAccessPanel(): bool
    {
        return $this === self::Admin || $this === self::Moderator;
    }

    /**
     * Роль не ниже требуемой (админ выше модератора).
     */
    public function atLeast(self $role): bool
    {
        return $this->rank() >= $role->rank();
    }

    public function label(): string
    {
        return match ($this) {
            self::Client => 'Заказчик',
            self::Specialist => 'Мастер',
            self::Moderator => 'Модератор',
            self::Admin => 'Администратор',
        };
    }
}
