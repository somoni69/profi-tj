<?php

declare(strict_types=1);

namespace App\Modules\Orders\Console;

use App\Enums\OrderStatus;
use App\Modules\Orders\Models\Order;
use App\Modules\Orders\Services\OrderService;
use Illuminate\Console\Command;
use Illuminate\Validation\ValidationException;
use Throwable;

/**
 * Отмена брошенных заказов: опубликован, а мастер так и не выбран.
 *
 * Без этого деньги за отклики на такой заказ не возвращались никогда: возврат
 * работает только для отменённых и завершённых заказов. Отмена идёт тем же
 * путём, что и у клиента: отклики без открытых контактов возвращаются сразу.
 *
 * Срок — config('profi.orders.stale_after_days'), по умолчанию 7 дней от
 * создания заказа.
 */
class CancelStaleOrdersCommand extends Command
{
    protected $signature = 'orders:cancel-stale
        {--days= : Через сколько дней закрывать заказ (по умолчанию — из config)}';

    protected $description = 'Отменить заказы без выбранного мастера и вернуть деньги за отклики';

    public function handle(OrderService $orders): int
    {
        $days = (int) ($this->option('days') ?? config('profi.orders.stale_after_days', 7));

        if ($days < 1) {
            $days = 7;
        }

        $cancelled = 0;
        $failed = 0;

        Order::query()
            ->where('status', OrderStatus::Published)
            ->where('created_at', '<=', now()->subDays($days))
            ->chunkById(100, function ($stale) use ($orders, &$cancelled, &$failed): void {
                foreach ($stale as $order) {
                    try {
                        $orders->cancelStale($order);
                        $cancelled++;
                    } catch (ValidationException) {
                        // Клиент успел выбрать мастера или отменить сам.
                    } catch (Throwable $e) {
                        // Один сломанный заказ не должен останавливать остальные.
                        $failed++;
                        report($e);
                    }
                }
            });

        $this->info("Брошенные заказы: отменено {$cancelled}, ошибок {$failed}.");

        return $failed === 0 ? self::SUCCESS : self::FAILURE;
    }
}
