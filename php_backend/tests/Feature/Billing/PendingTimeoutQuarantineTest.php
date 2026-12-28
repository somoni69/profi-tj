<?php

declare(strict_types=1);

use App\Modules\Billing\Models\PaymentInvoice;
use App\Modules\Billing\Models\WebhookQuarantine;
use App\Modules\Billing\Services\WebhookQuarantinePruner;

/*
| Отметки о брошенных пополнениях (pending_timeout) и настоящие расхождения
| платежей считаются отдельно, а удалённая отметка не создаётся заново.
*/

function agedQuarantineRow(string $reason, int $minutesAgo): WebhookQuarantine
{
    $row = WebhookQuarantine::query()->create([
        'provider' => 'smartpay',
        'invoice_id' => null,
        'provider_invoice_id' => null,
        'reason' => $reason,
        'raw_body' => '',
    ]);

    $row->forceFill(['created_at' => now()->subMinutes($minutesAgo)])->save();

    return $row;
}

function stalePendingInvoice(int $hoursAgo = 25): PaymentInvoice
{
    $invoice = PaymentInvoice::factory()->create();
    $invoice->forceFill(['created_at' => now()->subHours($hoursAgo)])->save();

    return $invoice;
}

it('does not evict payment mismatches because of abandoned top-ups', function (): void {
    config([
        'profi.payments.webhook_quarantine_max_rows' => 2,
        'profi.payments.webhook_quarantine_max_pending_rows' => 3,
    ]);

    $mismatches = [
        agedQuarantineRow('Сумма вебхука не совпадает с инвойсом', 60),
        agedQuarantineRow('Пустой provider_invoice_id', 59),
    ];
    $pending = array_map(
        fn (int $minutesAgo): WebhookQuarantine => agedQuarantineRow('pending_timeout', $minutesAgo),
        [50, 40, 30, 20, 10],
    );

    expect(app(WebhookQuarantinePruner::class)->prune())->toBe(2);

    // Ушли только две самые старые отметки pending_timeout.
    expect(WebhookQuarantine::query()->pluck('id')->all())->toEqualCanonicalizing([
        $mismatches[0]->id,
        $mismatches[1]->id,
        $pending[2]->id,
        $pending[3]->id,
        $pending[4]->id,
    ]);
});

it('does not recreate marks beyond the limit', function (): void {
    config(['profi.payments.webhook_quarantine_max_pending_rows' => 2]);

    stalePendingInvoice(27);
    stalePendingInvoice(26);
    stalePendingInvoice(25);

    $this->artisan('billing:reconcile-pending-invoices')->assertSuccessful();

    $ids = WebhookQuarantine::query()->pluck('id')->all();
    expect($ids)->toHaveCount(2);

    // Чистке нечего вытеснять, следующая сверка ничего не добавляет.
    expect(app(WebhookQuarantinePruner::class)->prune())->toBe(0);
    $this->artisan('billing:reconcile-pending-invoices')->assertSuccessful();

    expect(WebhookQuarantine::query()->pluck('id')->all())->toEqualCanonicalizing($ids);
});

it('does not recreate a mark that expired by ttl', function (): void {
    $invoice = stalePendingInvoice();

    $this->artisan('billing:reconcile-pending-invoices')->assertSuccessful();
    expect(WebhookQuarantine::query()->where('invoice_id', $invoice->id)->count())->toBe(1);

    $this->travel(8)->days();

    expect(app(WebhookQuarantinePruner::class)->prune())->toBe(1);
    $this->artisan('billing:reconcile-pending-invoices')->assertSuccessful();

    expect(WebhookQuarantine::query()->count())->toBe(0);
});
