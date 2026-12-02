<?php

declare(strict_types=1);

namespace App\Modules\Orders\Services;

use App\Enums\BidStatus;
use App\Enums\OrderStatus;
use App\Modules\Billing\Contracts\WalletServiceInterface;
use App\Modules\Billing\DTOs\BidRefund;
use App\Modules\Billing\Exceptions\RefundNotAllowedException;
use App\Modules\Orders\Contracts\RefundExpiredBids;
use App\Modules\Orders\Models\OrderBid;
use Illuminate\Support\Facades\Log;
use Throwable;

/**
 * Возврат оплаты откликов отменённых заказов старше порога.
 * Живые published-заказы не выбираются. Статус Refunded пишет Orders.
 */
class RefundExpiredBidsAction implements RefundExpiredBids
{
    public function __construct(private readonly WalletServiceInterface $wallets) {}

    public function run(int $olderThanHours): array
    {
        $deadline = now()->subHours($olderThanHours);
        $refunded = 0;
        $failed = 0;

        OrderBid::query()
            ->whereIn('status', [BidStatus::Sent, BidStatus::ViewedByClient, BidStatus::Rejected])
            ->where('created_at', '<=', $deadline)
            ->whereHas('order', fn ($query) => $query->where('status', OrderStatus::Cancelled))
            ->chunkById(100, function ($bids) use (&$refunded, &$failed): void {
                foreach ($bids as $bid) {
                    try {
                        $this->wallets->refundBid(new BidRefund(
                            bidId: $bid->id,
                            specialistId: $bid->specialist_id,
                            orderId: $bid->order_id,
                            status: $bid->status,
                            walletTransactionId: $bid->wallet_transaction_id,
                        ));
                        $bid->forceFill(['status' => BidStatus::Refunded])->save();
                        $refunded++;
                    } catch (RefundNotAllowedException $e) {
                        Log::warning($e->getMessage());
                    } catch (Throwable $e) {
                        $failed++;
                        Log::error("bid {$bid->id}: {$e->getMessage()}");
                        report($e);
                    }
                }
            });

        return ['refunded' => $refunded, 'failed' => $failed];
    }
}
