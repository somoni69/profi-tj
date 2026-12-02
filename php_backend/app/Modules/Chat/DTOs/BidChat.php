<?php

declare(strict_types=1);

namespace App\Modules\Chat\DTOs;

/**
 * Данные отклика, достаточные чтобы открыть чат, без модели OrderBid.
 */
final readonly class BidChat
{
    public function __construct(
        public string $orderId,
        public string $clientId,
        public string $specialistId,
    ) {}
}
