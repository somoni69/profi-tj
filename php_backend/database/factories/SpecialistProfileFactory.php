<?php

declare(strict_types=1);

namespace Database\Factories;

use App\Modules\Auth\Models\User;
use App\Modules\Specialist\Models\SpecialistProfile;
use Illuminate\Database\Eloquent\Factories\Factory;

/**
 * @extends Factory<SpecialistProfile>
 */
class SpecialistProfileFactory extends Factory
{
    protected $model = SpecialistProfile::class;

    /**
     * @return array<string, mixed>
     */
    public function definition(): array
    {
        return [
            'user_id' => User::factory()->specialist(),
            'bio' => fake()->sentence(12),
            'experience_years' => fake()->numberBetween(0, 25),
            'is_verified_passport' => false,
            'rating_avg' => '0.00',
            'reviews_count' => 0,
            'completed_orders_count' => 0,
            'base_latitude' => null,
            'base_longitude' => null,
            'service_radius_km' => 15,
            'is_available' => true,
            'approved_at' => now(),
        ];
    }

    /** Анкета ещё не проверена. */
    public function awaitingApproval(): static
    {
        return $this->state(['approved_at' => null]);
    }
}
