<?php

declare(strict_types=1);

namespace App\Modules\Orders\Contracts;

interface RefundExpiredBids
{
    /**
     * Возврат оплаты откликов отменённых заказов старше порога.
     *
     * @return array{refunded: int, failed: int}
     */
    public function run(int $olderThanHours): array;
}
