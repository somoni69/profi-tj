<?php

declare(strict_types=1);

namespace App\Modules\Billing\Support;

use Ramsey\Uuid\Uuid;

/**
 * Стабильный UUID v5 номера для welcome-бонуса.
 *
 * wallet_transactions.reference_id — колонка uuid. SHA-256 (64 hex)
 * PostgreSQL отвергает, а SQLite тип не проверяет, поэтому тесты это
 * не ловили и бонус на проде не начислялся. UUID v5 детерминирован:
 * один номер → один reference_id, даже после удаления аккаунта.
 */
final class PhoneBonusReference
{
    /**
     * Проектный namespace (RFC 4122). Менять нельзя: сломает идемпотентность
     * уже выданных бонусов.
     */
    private const NAMESPACE = 'a3f1c2e4-7b59-5d0e-8c41-6e2b9a0d4f17';

    public static function id(?string $phone): ?string
    {
        if ($phone === null || $phone === '') {
            return null;
        }

        return Uuid::uuid5(Uuid::fromString(self::NAMESPACE), $phone)->toString();
    }
}
