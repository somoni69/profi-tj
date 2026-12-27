<?php

declare(strict_types=1);

namespace App\Modules\Billing\Console;

use App\Modules\Orders\Contracts\RefundExpiredBids;
use Illuminate\Console\Command;

/**
 * Крон возврата платных откликов: отменённые заказы и отклонённые отклики.
 * Выбор строк и смена статуса — в Orders. Здесь только запуск.
 * Живые published-заказы крон НЕ трогает (аудит C4).
 * Регистрация: hourly в BillingServiceProvider::boot().
 */
class RefundExpiredBidsCommand extends Command
{
    protected $signature = 'billing:refund-expired-bids';

    protected $description = 'Возврат оплаты откликов, по которым контакты не открыты за 48 ч (ledger bid_refund)';

    public function handle(RefundExpiredBids $refunds): int
    {
        $hours = (int) config('profi.billing.bid_refund_after_hours', 48);
        $result = $refunds->run($hours);

        $this->info("Возврат откликов: успешно {$result['refunded']}, ошибок {$result['failed']} (порог {$hours} ч).");

        return $result['failed'] > 0 ? self::FAILURE : self::SUCCESS;
    }
}
