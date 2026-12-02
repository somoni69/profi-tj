<?php

declare(strict_types=1);

namespace App\Modules\Billing\DTOs;

/**
 * Списание за отклик. Orders передаёт уже посчитанную цену категории.
 */
final readonly class BidCharge
{
    public function __construct(
        public string $specialistId,
        public string $orderId,
        public string $amountTjs,
        public string $orderTitle,
    ) {}
}
