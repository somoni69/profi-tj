<?php

declare(strict_types=1);

namespace App\Modules\Orders\Exceptions;

use App\Modules\Orders\Models\OrderBid;
use Illuminate\Validation\ValidationException;

/**
 * У мастера не хватает денег на открытие контакта. Для клиента это обычная
 * 422 по bid_id; отдельный тип нужен, чтобы после отката предупредить мастера.
 */
class ContactPaymentFailedException extends ValidationException
{
    public OrderBid $bid;

    public static function forBid(OrderBid $bid): self
    {
        $exception = self::withMessages([
            'bid_id' => 'Мастер не может оплатить открытие контакта: на его балансе недостаточно средств.',
        ]);
        $exception->bid = $bid;

        return $exception;
    }
}
