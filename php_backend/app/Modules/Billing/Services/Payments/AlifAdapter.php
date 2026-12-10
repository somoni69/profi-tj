<?php

declare(strict_types=1);

namespace App\Modules\Billing\Services\Payments;

/**
 * Alif Business (https://alif.tj/ru/business/acquiring).
 * Боевой эндпоинт уточняется при интеграции.
 */
class AlifAdapter extends AbstractPaymentAdapter
{
    public function provider(): string
    {
        return 'alif';
    }

    protected function checkoutPath(): string
    {
        return 'business/acquiring/checkout';
    }
}
