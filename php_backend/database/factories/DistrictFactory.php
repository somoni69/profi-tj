<?php

declare(strict_types=1);

namespace Database\Factories;

use App\Modules\Catalog\Models\District;
use App\Modules\Catalog\Models\City;
use Illuminate\Database\Eloquent\Factories\Factory;

/**
 * @extends Factory<District>
 */
class DistrictFactory extends Factory
{
    protected $model = District::class;

    /**
     * @return array<string, mixed>
     */
    public function definition(): array
    {
        return [
            'city_id' => City::factory(),
            'name_ru' => fake()->word(),
            'name_tg' => fake()->word(),
        ];
    }
}
