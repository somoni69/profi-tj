<?php

declare(strict_types=1);

namespace App\Modules\Chat\Contracts;

use App\Modules\Chat\Models\Chat;
use App\Modules\Orders\Models\OrderBid;

/**
 * Открытие чата по отклику (реализует wave-2, модуль Chat).
 * Идемпотентно: UNIQUE(order_id, specialist_id) — повторный вызов возвращает существующий чат.
 */
interface ChatServiceInterface
{
    public function openForBid(OrderBid $bid): Chat;
}
