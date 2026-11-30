<?php

declare(strict_types=1);

use App\Enums\InvoiceStatus;
use App\Modules\Billing\Models\PaymentInvoice;
use App\Modules\Billing\Models\WebhookQuarantine;
use Illuminate\Console\Scheduling\Schedule;

it('flags a pending invoice older than the threshold and leaves a fresh one', function () {
    $stale = PaymentInvoice::factory()->create([
        'provider' => 'smartpay',
        'status' => InvoiceStatus::Pending,
        'amount_tjs' => '50.00',
    ]);
    $stale->forceFill(['created_at' => now()->subHours(25)])->save();

    $fresh = PaymentInvoice::factory()->create([
        'provider' => 'alif',
        'status' => InvoiceStatus::Pending,
        'amount_tjs' => '20.00',
    ]);

    $this->artisan('billing:reconcile-pending-invoices')->assertSuccessful();
    $this->artisan('billing:reconcile-pending-invoices')->assertSuccessful();

    expect(WebhookQuarantine::query()->where('reason', 'pending_timeout')->count())->toBe(1)
        ->and(WebhookQuarantine::query()->where('invoice_id', $stale->id)->value('reason'))->toBe('pending_timeout')
        ->and(WebhookQuarantine::query()->where('invoice_id', $fresh->id)->exists())->toBeFalse()
        ->and($stale->fresh()->status)->toBe(InvoiceStatus::Pending);
});

it('registers pending-invoice reconciliation on an hourly schedule', function () {
    $events = collect(app(Schedule::class)->events())
        ->filter(fn ($event) => str_contains((string) $event->command, 'billing:reconcile-pending-invoices'));

    expect($events)->toHaveCount(1)
        ->and($events->first()->expression)->toBe('0 * * * *');
});
