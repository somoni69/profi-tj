<?php

declare(strict_types=1);

namespace App\Modules\Billing\DTOs;

use App\Enums\BidStatus;

/**
 * Возврат оплаты отклика. Статус передаёт Orders под своей блокировкой.
 * Смену статуса отклика делает Orders, не ledger.
 */
final readonly class BidRefund
{
    public function __construct(
        public string $bidId,
        public string $specialistId,
        public string $orderId,
        public BidStatus $status,
        public ?string $walletTransactionId,
    ) {}
}
