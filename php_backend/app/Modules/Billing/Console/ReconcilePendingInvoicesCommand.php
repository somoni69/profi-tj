<?php

declare(strict_types=1);

namespace App\Modules\Billing\Console;

use App\Enums\InvoiceStatus;
use App\Modules\Billing\Models\PaymentInvoice;
use App\Modules\Billing\Models\WebhookQuarantine;
use App\Modules\Billing\Services\WebhookQuarantinePruner;
use Illuminate\Console\Command;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Support\Facades\Log;

/**
 * Сверка инвойсов, которые зависли в pending: вебхук не пришёл.
 * Статус не меняем — поздний вебхук всё ещё может зачислить оплату.
 * Строка карантина — сигнал для ручной проверки, повтор команды её не дублирует.
 *
 * Удалённые чисткой отметки не создаются заново, иначе таблица крутилась бы
 * вхолостую каждый час:
 *  - инвойс старше порога + TTL карантина уже отметили, и отметка истекла;
 *  - сверх лимита отметок новые не пишем: чистка тут же вытеснила бы старые.
 */
class ReconcilePendingInvoicesCommand extends Command
{
    protected $signature = 'billing:reconcile-pending-invoices';

    protected $description = 'Отметить инвойсы, которые слишком долго остаются в pending';

    public function handle(WebhookQuarantinePruner $pruner): int
    {
        $hours = (int) config('profi.billing.pending_invoice_after_hours', 24);
        $deadline = now()->subHours($hours);
        $ttl = $pruner->ttlHours();
        $max = $pruner->maxPendingRows();
        $flagged = 0;
        $limitReached = false;

        $existing = WebhookQuarantine::query()
            ->where('reason', WebhookQuarantine::REASON_PENDING_TIMEOUT)
            ->count();

        PaymentInvoice::query()
            ->where('status', InvoiceStatus::Pending)
            ->where('created_at', '<=', $deadline)
            ->when($ttl > 0, fn (Builder $query): Builder => $query
                ->where('created_at', '>', $deadline->copy()->subHours($ttl)))
            ->chunkById(100, function ($invoices) use (&$flagged, &$limitReached, $existing, $max): bool {
                $ids = $invoices->pluck('id');

                $already = WebhookQuarantine::query()
                    ->where('reason', WebhookQuarantine::REASON_PENDING_TIMEOUT)
                    ->whereIn('invoice_id', $ids)
                    ->pluck('invoice_id');

                foreach ($invoices as $invoice) {
                    if ($already->contains($invoice->id)) {
                        continue;
                    }

                    if ($max > 0 && $existing + $flagged >= $max) {
                        $limitReached = true;

                        return false;
                    }

                    WebhookQuarantine::query()->create([
                        'provider' => $invoice->provider,
                        'invoice_id' => $invoice->id,
                        'provider_invoice_id' => $invoice->provider_invoice_id,
                        'reason' => WebhookQuarantine::REASON_PENDING_TIMEOUT,
                        'raw_body' => '',
                    ]);

                    $flagged++;
                }

                return true;
            });

        if ($limitReached) {
            Log::warning('payment.pending_timeout_limit_reached', ['max_rows' => $max]);
        }

        $this->info("Зависшие инвойсы: отмечено {$flagged} (порог {$hours} ч).");

        return self::SUCCESS;
    }
}
