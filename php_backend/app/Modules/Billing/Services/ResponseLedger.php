<?php

declare(strict_types=1);

namespace App\Modules\Billing\Services;

use App\Modules\Billing\Contracts\ResponseLedgerInterface;
use App\Modules\Billing\Exceptions\NoResponsesLeftException;
use App\Modules\Billing\Models\ResponseAccount;
use App\Modules\Billing\Models\ResponseEntry;
use Illuminate\Support\Facades\DB;

class ResponseLedger implements ResponseLedgerInterface
{
    public function spendForOrder(string $userId, string $orderId): void
    {
        DB::transaction(function () use ($userId, $orderId): void {
            $account = $this->lock($userId);

            if ($account->companyActive()) {
                return;
            }

            if ($account->responses_left < 1) {
                throw new NoResponsesLeftException;
            }

            $this->move($account, -1, orderId: $orderId);
        });
    }

    public function addForPurchase(string $userId, int $responses, string $purchaseId): void
    {
        DB::transaction(fn () => $this->move($this->lock($userId), $responses, purchaseId: $purchaseId));
    }

    /**
     * Продлить тариф компании: от конца действующего срока или от сегодня.
     */
    public function extendCompany(string $userId, int $days): void
    {
        DB::transaction(function () use ($userId, $days): void {
            $account = $this->lock($userId);
            $from = $account->companyActive() ? $account->company_until : now();
            $account->forceFill(['company_until' => $from->copy()->addDays($days)])->save();
        });
    }

    private function lock(string $userId): ResponseAccount
    {
        ResponseAccount::query()->createOrFirst(['user_id' => $userId]);

        return ResponseAccount::query()->whereKey($userId)->lockForUpdate()->firstOrFail();
    }

    private function move(ResponseAccount $account, int $delta, ?string $purchaseId = null, ?string $orderId = null): void
    {
        $left = $account->responses_left + $delta;
        $account->forceFill(['responses_left' => $left])->save();

        ResponseEntry::query()->create([
            'user_id' => $account->user_id,
            'delta' => $delta,
            'balance_after' => $left,
            'purchase_id' => $purchaseId,
            'order_id' => $orderId,
        ]);
    }
}
