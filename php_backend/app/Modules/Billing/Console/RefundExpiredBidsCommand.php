<?php

declare(strict_types=1);

namespace App\Modules\Billing\Console;

use App\Enums\BidStatus;
use App\Enums\OrderStatus;
use App\Modules\Billing\Contracts\WalletServiceInterface;
use App\Modules\Billing\Exceptions\RefundNotAllowedException;
use App\Modules\Orders\Models\OrderBid;
use Illuminate\Console\Command;
use Throwable;

/**
 * Крон возврата платных откликов по ОТМЕНЁННЫМ заказам: контакты не открыты
 * (sent/viewed_by_client/rejected) → refundBid. Возврат положен при отмене
 * заказа (api-contract.md: сразу при cancel, крон добивает зависшие после
 * сбоя). Живые published-заказы крон НЕ трогает: иначе через 48 ч все лиды
 * откатывались и заказ становился неработоспособным (аудит C4).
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
            ->whereIn('status', [BidStatus::Sent, BidStatus::ViewedByClient, BidStatus::Rejected])
            ->where('created_at', '<=', $deadline)
            ->whereHas('order', fn ($query) => $query->where('status', OrderStatus::Cancelled))
            ->chunkById(100, function ($bids) use ($wallets, &$refunded, &$failed): void {
                foreach ($bids as $bid) {
                    try {
                        $wallets->refundBid($bid);
                        $refunded++;
                    } catch (RefundNotAllowedException $e) {
                        $this->warn($e->getMessage());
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
