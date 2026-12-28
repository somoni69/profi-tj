<?php

declare(strict_types=1);

namespace Tests\Feature\Orders\Support;

use App\Modules\Billing\Contracts\ResponseLedgerInterface;
use App\Modules\Billing\Exceptions\NoResponsesLeftException;

/**
 * Фейк счётчика откликов: пишет вызовы, умеет отвечать «откликов нет».
 */
class FakeResponseLedger implements ResponseLedgerInterface
{
    /** @var list<array{0: string, 1: string}> мастер и заказ */
    public array $spent = [];

    public bool $empty = false;

    public function spendForOrder(string $userId, string $orderId): void
    {
        if ($this->empty) {
            throw new NoResponsesLeftException;
        }

        $this->spent[] = [$userId, $orderId];
    }
}
