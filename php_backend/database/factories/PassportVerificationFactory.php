<?php

declare(strict_types=1);

namespace Database\Factories;

use App\Modules\Auth\Models\User;
use App\Modules\Verification\Models\PassportVerification;
use Illuminate\Database\Eloquent\Factories\Factory;

/**
 * @extends Factory<PassportVerification>
 */
class PassportVerificationFactory extends Factory
{
    protected $model = PassportVerification::class;

    /**
     * @return array<string, mixed>
     */
    public function definition(): array
    {
        return [
            'user_id' => User::factory()->specialist(),
            'passport_front_s3_key' => 'kyc/'.fake()->uuid().'.jpg',
            'passport_selfie_s3_key' => 'kyc/'.fake()->uuid().'.jpg',
            'status' => 'pending',
            'rejection_reason' => null,
            'reviewed_by' => null,
            'reviewed_at' => null,
        ];
    }
}
