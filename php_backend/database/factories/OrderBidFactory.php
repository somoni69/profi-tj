<?php

declare(strict_types=1);

namespace Database\Factories;

use App\Modules\Auth\Models\User;
use App\Modules\Orders\Models\Order;
use App\Modules\Orders\Models\OrderBid;
use Illuminate\Database\Eloquent\Factories\Factory;

/**
 * @extends Factory<OrderBid>
 */
class OrderBidFactory extends Factory
{
    protected $model = OrderBid::class;

    /**
     * @return array<string, mixed>
     */
    public function definition(): array
    {
        return [
            'order_id' => Order::factory(),
            'specialist_id' => User::factory()->specialist(),
            'proposed_price_tjs' => '150.00',
            'message' => fake()->sentence(10),
            'status' => 'sent',
        ];
    }
}
