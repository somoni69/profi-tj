<?php

declare(strict_types=1);

namespace Database\Factories;

use App\Modules\Billing\Models\Wallet;
use App\Modules\Auth\Models\User;
use Illuminate\Database\Eloquent\Factories\Factory;

/**
 * @extends Factory<Wallet>
 */
class WalletFactory extends Factory
{
    protected $model = Wallet::class;

    /**
     * @return array<string, mixed>
     */
    public function definition(): array
    {
        return [
            'user_id' => User::factory(),
            'balance_tjs' => '0.00',
            'bonus_balance_tjs' => '0.00',
        ];
    }
}
