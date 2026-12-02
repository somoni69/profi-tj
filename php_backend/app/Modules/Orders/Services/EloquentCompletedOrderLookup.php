<?php

declare(strict_types=1);

namespace App\Modules\Orders\Services;

use App\Enums\OrderStatus;
use App\Modules\Orders\Contracts\CompletedOrderLookup;
use App\Modules\Orders\DTOs\CompletedOrder;
use App\Modules\Orders\Models\Order;

class EloquentCompletedOrderLookup implements CompletedOrderLookup
{
    public function find(string $orderId): ?CompletedOrder
    {
        $order = Order::query()->find($orderId);

        if ($order === null) {
            return null;
        }

        $status = $order->status;

        return new CompletedOrder(
            id: $order->id,
            clientId: $order->client_id,
            status: $status instanceof OrderStatus ? $status->value : (string) $status,
            chosenSpecialistId: $order->chosen_specialist_id,
        );
    }
}
