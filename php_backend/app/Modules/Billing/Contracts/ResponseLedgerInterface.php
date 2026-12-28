<?php

declare(strict_types=1);

namespace App\Modules\Billing\Contracts;

/**
 * Счётчик откликов мастера.
 */
interface ResponseLedgerInterface
{
    /**
     * Списать один отклик за заказ. С действующим тарифом компании не списывает.
     * Бросает NoResponsesLeftException (402), если откликов нет.
     */
    public function spendForOrder(string $userId, string $orderId): void;
}
