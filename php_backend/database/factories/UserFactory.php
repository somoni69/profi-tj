<?php

declare(strict_types=1);

namespace Database\Factories;

use App\Modules\Auth\Models\User;
use Illuminate\Database\Eloquent\Factories\Factory;

/**
 * @extends Factory<User>
 */
class UserFactory extends Factory
{
    protected $model = User::class;

    /**
     * @return array<string, mixed>
     */
    public function definition(): array
    {
        return [
            'phone' => '+992'.fake()->unique()->numerify('#########'), // +992XXXXXXXXX
            'name' => fake()->name(),
            'avatar_url' => null,
            'city_id' => null,
            'active_role' => 'client',
            'is_specialist_activated' => false,
            'locale' => 'ru',
            'fcm_token' => null,
            'status' => 'active',
        ];
    }

    public function specialist(): static
    {
        return $this->state(fn (array $attributes) => [
            'active_role' => 'specialist',
            'is_specialist_activated' => true,
        ]);
    }

    public function blocked(): static
    {
        return $this->state(fn (array $attributes) => [
            'status' => 'blocked',
        ]);
    }

    public function admin(): static
    {
        return $this->state(fn (array $attributes) => [
            'is_admin' => true,
        ]);
    }
}
