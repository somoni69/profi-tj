<?php

declare(strict_types=1);

namespace Database\Factories;

use App\Modules\Orders\Models\OrderAttachment;
use App\Modules\Orders\Models\Order;
use Illuminate\Database\Eloquent\Factories\Factory;

/**
 * @extends Factory<OrderAttachment>
 */
class OrderAttachmentFactory extends Factory
{
    protected $model = OrderAttachment::class;

    /**
     * @return array<string, mixed>
     */
    public function definition(): array
    {
        return [
            'order_id' => Order::factory(),
            's3_key' => 'orders/'.fake()->uuid().'.jpg',
            'sort_order' => 0,
        ];
    }
}
