<?php

declare(strict_types=1);

namespace App\Modules\Billing\Console;

use App\Enums\InvoiceStatus;
use App\Modules\Billing\Models\PaymentInvoice;
use App\Modules\Billing\Models\WebhookQuarantine;
use Illuminate\Console\Command;

/**
 * Сверка инвойсов, которые зависли в pending: вебхук не пришёл.
 * Статус не меняем — поздний вебхук всё ещё может зачислить оплату.
 * Строка карантина — сигнал для ручной проверки, повтор команды её не дублирует.
 */
class ReconcilePendingInvoicesCommand extends Command
{
    protected $signature = 'billing:reconcile-pending-invoices';

    protected $description = 'Отметить инвойсы, которые слишком долго остаются в pending';

    public function handle(): int
    {
        $hours = (int) config('profi.billing.pending_invoice_after_hours', 24);
        $deadline = now()->subHours($hours);
        $flagged = 0;

        PaymentInvoice::query()
            ->where('status', InvoiceStatus::Pending)
            ->where('created_at', '<=', $deadline)
            ->orderBy('id')
            ->chunkById(100, function ($invoices) use (&$flagged): void {
                $ids = $invoices->pluck('id');

                $already = WebhookQuarantine::query()
                    ->where('reason', 'pending_timeout')
                    ->whereIn('invoice_id', $ids)
                    ->pluck('invoice_id');

                foreach ($invoices as $invoice) {
                    if ($already->contains($invoice->id)) {
                        continue;
                    }

                    WebhookQuarantine::query()->create([
                        'provider' => $invoice->provider,
                        'invoice_id' => $invoice->id,
                        'provider_invoice_id' => $invoice->provider_invoice_id,
                        'reason' => 'pending_timeout',
                        'raw_body' => '',
                    ]);

                    $flagged++;
                }
            });

        $this->info("Зависшие инвойсы: отмечено {$flagged} (порог {$hours} ч).");

        return self::SUCCESS;
    }
}
