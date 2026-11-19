<?php

declare(strict_types=1);

namespace Database\Factories;

use App\Modules\Chat\Models\Chat;
use App\Modules\Auth\Models\User;
use App\Modules\Orders\Models\Order;
use Illuminate\Database\Eloquent\Factories\Factory;

/**
 * @extends Factory<Chat>
 */
class ChatFactory extends Factory
{
    protected $model = Chat::class;

    /**
     * @return array<string, mixed>
     */
    public function definition(): array
    {
        return [
            'order_id' => Order::factory(),
            'client_id' => User::factory(),
            'specialist_id' => User::factory()->specialist(),
            'last_message_at' => null,
        ];
    }
}
