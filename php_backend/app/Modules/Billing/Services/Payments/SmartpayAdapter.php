<?php

declare(strict_types=1);

namespace App\Modules\Billing\Services\Payments;

/**
 * Smartpay (https://smartpay.tj). Боевой эндпоинт уточняется при интеграции.
 */
class SmartpayAdapter extends AbstractPaymentAdapter
{
    public function provider(): string
    {
        return 'smartpay';
    }

    protected function checkoutPath(): string
    {
        return 'payment/checkout';
    }
}
