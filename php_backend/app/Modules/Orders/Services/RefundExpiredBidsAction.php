<?php

declare(strict_types=1);

namespace App\Modules\Orders\Services;

use App\Enums\BidStatus;
use App\Enums\OrderStatus;
use App\Enums\UserStatus;
use App\Modules\Billing\Contracts\WalletServiceInterface;
use App\Modules\Billing\DTOs\BidRefund;
use App\Modules\Billing\Exceptions\RefundNotAllowedException;
use App\Modules\Orders\Contracts\RefundExpiredBids;
use App\Modules\Orders\Jobs\SendPushJob;
use App\Modules\Orders\Models\OrderBid;
use App\Support\Contracts\NotificationFeed;
use Illuminate\Support\Facades\Log;
use Throwable;

/**
 * Возврат оплаты откликов, по которым мастера уже не выберут, старше порога.
 *
 * Отбор:
 * - заказ cancelled → возвращаем sent/viewed_by_client/rejected (заказ не
 *   принимает отклики, деньги мастера не должны сгорать);
 * - заказ in_progress или completed → возвращаем только rejected: choose()
 *   переводит в него все остальные отклики, и обратно пути нет. Ждать
 *   завершения нельзя: если клиент его не нажмёт, деньги зависнут навсегда.
 *   contacts_exchanged/accepted не возвращаются (контакт уже показан мастеру).
 *
 * Заказы published не выбираются: клиент ещё может выбрать любого.
 * Статус Refunded пишет Orders.
 */
class RefundExpiredBidsAction implements RefundExpiredBids
{
    public function __construct(
        private readonly WalletServiceInterface $wallets,
        private readonly NotificationFeed $feed,
    ) {}

    public function run(int $olderThanHours): array
    {
        $deadline = now()->subHours($olderThanHours);
        $refunded = 0;
        $failed = 0;

        OrderBid::query()
            ->with(['specialist', 'order'])
            ->where('created_at', '<=', $deadline)
            ->where(function ($query): void {
                $query
                    ->where(function ($cancelled): void {
                        $cancelled
                            ->whereHas('order', fn ($order) => $order->where('status', OrderStatus::Cancelled))
                            ->whereIn('status', [BidStatus::Sent, BidStatus::ViewedByClient, BidStatus::Rejected]);
                    })
                    ->orWhere(function ($rejected): void {
                        $rejected
                            ->whereHas('order', fn ($order) => $order->whereIn('status', [
                                OrderStatus::InProgress,
                                OrderStatus::Completed,
                            ]))
                            ->where('status', BidStatus::Rejected);
                    });
            })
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
                        $this->notifyRefunded($bid);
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

    /**
     * Best-effort: деньги уже возвращены, сбой уведомления не считается
     * ошибкой возврата.
     */
    private function notifyRefunded(OrderBid $bid): void
    {
        rescue(function () use ($bid): void {
            $master = $bid->specialist;

            if ($master === null || $master->status !== UserStatus::Active) {
                return;
            }

            $title = $bid->order?->title ?? '';
            [$heading, $body] = ($master->locale ?? 'ru') === 'tg'
                ? ['Маблағи пешниҳод баргашт', "{$bid->paid_amount_tjs} сомонӣ барои пешниҳод ба фармоиши «{$title}» ба тавозуни шумо баргашт."]
                : ['Деньги за отклик вернулись', "{$bid->paid_amount_tjs} TJS за отклик на заказ «{$title}» снова на вашем балансе."];
            $data = ['order_id' => $bid->order_id, 'bid_id' => $bid->id];
            $dedupeKey = "bid:{$bid->id}:refunded";

            $this->feed->record($master, 'bid_refunded', $heading, $body, $data, dedupeKey: $dedupeKey);
            SendPushJob::dispatch($master, $heading, $body, ['type' => 'bid_refunded', ...$data], $dedupeKey);
        });
    }
}
