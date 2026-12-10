<?php

declare(strict_types=1);

namespace App\Modules\Billing\Services\Payments;

/**
 * Эсхата (https://www.eskhata.com/business/eskhata-merchant).
 * Боевой эндпоинт уточняется при интеграции.
 */
class EskhataAdapter extends AbstractPaymentAdapter
{
    public function provider(): string
    {
        return 'eskhata';
    }

    protected function checkoutPath(): string
    {
        return 'merchant/checkout';
    }
}
