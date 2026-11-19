<?php

declare(strict_types=1);

namespace Database\Factories;

use App\Modules\Orders\Models\Order;
use App\Modules\Auth\Models\User;
use App\Modules\Catalog\Models\Category;
use App\Modules\Catalog\Models\City;
use Illuminate\Database\Eloquent\Factories\Factory;

/**
 * @extends Factory<Order>
 */
class OrderFactory extends Factory
{
    protected $model = Order::class;

    /**
     * @return array<string, mixed>
     */
    public function definition(): array
    {
        return [
            'client_id' => User::factory(),
            'category_id' => Category::factory(),
            'city_id' => City::factory(),
            'district_id' => null,
            'title' => fake()->sentence(4),
            'description' => fake()->paragraph(),
            'budget_tjs' => '100.00',
            'address_text' => null,
            'location_latitude' => null,
            'location_longitude' => null,
            'desired_date' => null,
            'urgency' => 'flexible',
            'status' => 'published',
            'chosen_specialist_id' => null,
            'bids_count' => 0,
        ];
    }
}
