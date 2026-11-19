<?php

declare(strict_types=1);

namespace Database\Factories;

use App\Modules\Billing\Models\WalletTransaction;
use App\Modules\Auth\Models\User;
use Illuminate\Database\Eloquent\Factories\Factory;

/**
 * @extends Factory<WalletTransaction>
 */
class WalletTransactionFactory extends Factory
{
    protected $model = WalletTransaction::class;

    /**
     * @return array<string, mixed>
     */
    public function definition(): array
    {
        return [
            'user_id' => User::factory(),
            'type' => 'topup',
            'amount_tjs' => '50.00',
            'balance_type' => 'real',
            'balance_after_tjs' => '50.00',
            'reference_type' => null,
            'reference_id' => null,
            'description' => 'Пополнение баланса',
        ];
    }
}
