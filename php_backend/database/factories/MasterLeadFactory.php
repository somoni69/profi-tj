<?php

declare(strict_types=1);

namespace Database\Factories;

use App\Modules\Specialist\Models\MasterLead;
use Illuminate\Database\Eloquent\Factories\Factory;

/**
 * @extends Factory<MasterLead>
 */
class MasterLeadFactory extends Factory
{
    protected $model = MasterLead::class;

    /**
     * @return array<string, mixed>
     */
    public function definition(): array
    {
        return [
            'name' => fake()->name(),
            'phone' => '+992'.fake()->unique()->numerify('#########'),
            'city_slug' => 'dushanbe',
            'category_slug' => 'santekhniki',
            'experience_years' => fake()->numberBetween(0, 30),
            'comment' => fake()->optional()->sentence(),
            'status' => 'new',
        ];
    }
}
