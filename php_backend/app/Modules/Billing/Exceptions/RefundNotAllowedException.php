<?php

declare(strict_types=1);

namespace App\Modules\Billing\Exceptions;

use RuntimeException;

/**
 * Возврат отклика запрещён: контакты уже открыты или мастер выбран.
 * Деньги не двигаются, статус отклика не меняется.
 */
class RefundNotAllowedException extends RuntimeException
{
    public function __construct(string $bidId)
    {
        parent::__construct("refundBid: возврат отклика {$bidId} запрещён — контакты уже открыты или мастер выбран.");
    }
}
