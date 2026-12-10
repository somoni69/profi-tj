<?php

declare(strict_types=1);

namespace App\Modules\Billing\Services\Payments;

/**
 * DC Next (https://dcnext-ecom.dc.tj). Боевой эндпоинт уточняется при интеграции.
 */
class DcNextAdapter extends AbstractPaymentAdapter
{
    public function provider(): string
    {
        return 'dcnext';
    }

    protected function checkoutPath(): string
    {
        return 'ecom/checkout';
    }
}
