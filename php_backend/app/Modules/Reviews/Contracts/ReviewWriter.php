<?php

declare(strict_types=1);

namespace App\Modules\Reviews\Contracts;

use App\Modules\Auth\Models\User;
use App\Modules\Reviews\Models\Review;

interface ReviewWriter
{
    /**
     * Отзыв клиента на свой завершённый заказ, один раз.
     */
    public function createForOrder(string $orderId, User $client, int $rating, ?string $comment): Review;
}
