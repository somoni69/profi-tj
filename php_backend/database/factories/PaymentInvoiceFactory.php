<?php

declare(strict_types=1);

namespace Database\Factories;

use App\Modules\Billing\Models\PaymentInvoice;
use App\Modules\Auth\Models\User;
use Illuminate\Database\Eloquent\Factories\Factory;

/**
 * @extends Factory<PaymentInvoice>
 */
class PaymentInvoiceFactory extends Factory
{
    protected $model = PaymentInvoice::class;

    /**
     * @return array<string, mixed>
     */
    public function definition(): array
    {
        return [
            'user_id' => User::factory(),
            'provider' => 'smartpay',
            'provider_invoice_id' => null,
            'amount_tjs' => '50.00',
            'status' => 'pending',
            'checkout_url' => null,
            'paid_at' => null,
        ];
    }
}
