<?php

declare(strict_types=1);

namespace App\Modules\Orders\Contracts;

use App\Modules\Orders\DTOs\CompletedOrder;

interface CompletedOrderLookup
{
    public function find(string $orderId): ?CompletedOrder;
}
