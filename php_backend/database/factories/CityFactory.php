<?php

declare(strict_types=1);

namespace Database\Factories;

use App\Modules\Catalog\Models\City;
use Illuminate\Database\Eloquent\Factories\Factory;

/**
 * @extends Factory<City>
 */
class CityFactory extends Factory
{
    protected $model = City::class;

    /**
     * @return array<string, mixed>
     */
    public function definition(): array
    {
        return [
            'slug' => fake()->unique()->slug(2),
            'name_ru' => fake()->city(),
            'name_tg' => fake()->city(),
            'center_lat' => fake()->latitude(37, 41),
            'center_lng' => fake()->longitude(67, 71),
            'is_active' => true,
        ];
    }
}
