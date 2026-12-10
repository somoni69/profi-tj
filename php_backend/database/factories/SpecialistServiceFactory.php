<?php

declare(strict_types=1);

namespace Database\Factories;

use App\Modules\Auth\Models\User;
use App\Modules\Catalog\Models\Category;
use App\Modules\Specialist\Models\SpecialistService;
use Illuminate\Database\Eloquent\Factories\Factory;

/**
 * @extends Factory<SpecialistService>
 */
class SpecialistServiceFactory extends Factory
{
    protected $model = SpecialistService::class;

    /**
     * @return array<string, mixed>
     */
    public function definition(): array
    {
        return [
            'user_id' => User::factory()->specialist(),
            'category_id' => Category::factory(),
            'price_from_tjs' => fake()->randomElement(['30.00', '50.00', '100.00', '200.00']),
            'price_unit' => 'project',
            'comment' => null,
        ];
    }
}
