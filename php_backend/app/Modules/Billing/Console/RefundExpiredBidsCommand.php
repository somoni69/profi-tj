<?php

declare(strict_types=1);

namespace App\Modules\Billing\Console;

use App\Enums\BidStatus;
use App\Enums\OrderStatus;
use App\Modules\Billing\Contracts\WalletServiceInterface;
use App\Modules\Orders\Models\OrderBid;
use Illuminate\Console\Command;
use Throwable;

/**
 * Крон возврата платных откликов: контакты не открыты в течение
 * config('profi.billing.bid_refund_after_hours') (48 ч) → refundBid.
 *
 * Отбираются только bids со статусом sent/viewed_by_client (т.е. контакты
 * НЕ открыты: не contacts_exchanged/accepted) по заказам published/cancelled.
 * Отмена заказа агентом D вызывает refundBid напрямую — крон добивает зависшие.
 * Регистрация: hourly в BillingServiceProvider::boot().
 */
class RefundExpiredBidsCommand extends Command
{
    protected $signature = 'billing:refund-expired-bids';

    protected $description = 'Возврат оплаты откликов, по которым контакты не открыты за 48 ч (ledger bid_refund)';

    public function handle(WalletServiceInterface $wallets): int
    {
        $hours = (int) config('profi.billing.bid_refund_after_hours', 48);
        $deadline = now()->subHours($hours);

        $refunded = 0;
        $failed = 0;

        OrderBid::query()
            ->whereIn('status', [BidStatus::Sent, BidStatus::ViewedByClient])
            ->where('created_at', '<=', $deadline)
            ->whereHas('order', fn ($query) => $query->whereIn('status', [
                OrderStatus::Published,
                OrderStatus::Cancelled,
            ]))
            ->chunkById(100, function ($bids) use ($wallets, &$refunded, &$failed): void {
                foreach ($bids as $bid) {
                    try {
                        $wallets->refundBid($bid);
                        $refunded++;
                    } catch (Throwable $e) {
                        $failed++;
                        $this->error("bid {$bid->id}: {$e->getMessage()}");
                        report($e);
                    }
                }
            });

        $this->info("Возврат откликов: успешно {$refunded}, ошибок {$failed} (порог {$hours} ч).");

        return $failed > 0 ? self::FAILURE : self::SUCCESS;
    }
}