<?php

declare(strict_types=1);

namespace Database\Factories;

use App\Modules\Specialist\Models\SpecialistPortfolioItem;
use App\Modules\Auth\Models\User;
use Illuminate\Database\Eloquent\Factories\Factory;

/**
 * @extends Factory<SpecialistPortfolioItem>
 */
class SpecialistPortfolioItemFactory extends Factory
{
    protected $model = SpecialistPortfolioItem::class;

    /**
     * @return array<string, mixed>
     */
    public function definition(): array
    {
        return [
            'user_id' => User::factory()->specialist(),
            's3_key' => 'portfolio/'.fake()->uuid().'.jpg',
            'sort_order' => 0,
        ];
    }
}
