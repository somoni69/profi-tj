<?php

declare(strict_types=1);

namespace Database\Factories;

use App\Enums\PurchaseKind;
use App\Enums\PurchaseStatus;
use App\Modules\Auth\Models\User;
use App\Modules\Billing\Models\Purchase;
use Illuminate\Database\Eloquent\Factories\Factory;

/**
 * @extends Factory<Purchase>
 */
class PurchaseFactory extends Factory
{
    protected $model = Purchase::class;

    /**
     * @return array<string, mixed>
     */
    public function definition(): array
    {
        return [
            'user_id' => User::factory(),
            'kind' => PurchaseKind::Responses,
            'plan_code' => 'usto',
            'amount_tjs' => '100.00',
            'responses' => 10,
            'status' => PurchaseStatus::Pending,
        ];
    }
}
