<?php

declare(strict_types=1);

namespace App\Modules\Billing\DTOs;

/**
 * Списание за открытие контакта. Идемпотентность — по id отклика.
 */
final readonly class ContactOpenCharge
{
    public function __construct(
        public string $specialistId,
        public string $orderId,
        public string $bidId,
        public string $amountTjs,
        public string $orderTitle,
    ) {}
}
