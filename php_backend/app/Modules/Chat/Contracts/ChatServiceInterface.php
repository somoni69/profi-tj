<?php

declare(strict_types=1);

namespace App\Modules\Chat\Contracts;

use App\Modules\Chat\DTOs\BidChat;
use App\Modules\Chat\Models\Chat;

/**
 * Открытие чата по отклику (реализует wave-2, модуль Chat).
 * Идемпотентно: UNIQUE(order_id, specialist_id) — повторный вызов возвращает существующий чат.
 */
interface ChatServiceInterface
{
    public function openForBid(BidChat $bid): Chat;

    /**
     * Чат из анкеты мастера, без заказа. Повторный вызов вернёт тот же чат.
     */
    public function openDirect(string $clientId, string $specialistId): Chat;

    /**
     * Уже открытый чат этой пары, по заказу или из анкеты. Свежий — первым.
     */
    public function findBetween(string $clientId, string $specialistId): ?Chat;
}
