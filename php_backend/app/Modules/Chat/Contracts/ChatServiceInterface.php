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
}
