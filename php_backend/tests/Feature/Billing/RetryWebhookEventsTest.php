<?php

declare(strict_types=1);

use App\Enums\InvoiceStatus;
use App\Modules\Auth\Models\User;
use App\Modules\Billing\Contracts\WalletServiceInterface;
use App\Modules\Billing\Jobs\ProcessPaymentWebhookJob;
use App\Modules\Billing\Models\PaymentInvoice;
use App\Modules\Billing\Models\PaymentWebhookEvent;
use App\Modules\Billing\Models\Wallet;
use App\Modules\Billing\Models\WalletTransaction;
use Illuminate\Support\Carbon;
use Illuminate\Support\Facades\Queue;

/*
| Принятый вебхук, который не обработала очередь: провайдер получил 200 и не
| повторит. Событие нельзя удалить чисткой, его ставит в очередь команда.
*/

function storedWebhookEvent(string $rawBody, Carbon $createdAt, ?Carbon $processedAt = null): PaymentWebhookEvent
{
    return PaymentWebhookEvent::query()->create([
        'provider' => 'smartpay',
        'body_hash' => hash('sha256', $rawBody),
        'invoice_id' => null,
        'raw_body' => $rawBody,
        'processed_at' => $processedAt,
        'created_at' => $createdAt,
    ]);
}

it('queues only stuck events inside the retention window', function (): void {
    Queue::fake();

    $stuck = storedWebhookEvent('{"n":1}', now()->subMinutes(20));
    storedWebhookEvent('{"n":2}', now()->subMinutes(5));
    storedWebhookEvent('{"n":3}', now()->subDays(31));
    storedWebhookEvent('{"n":4}', now()->subMinutes(20), now()->subMinutes(19));

    $this->artisan('billing:retry-webhook-events')->assertSuccessful();

    Queue::assertPushed(ProcessPaymentWebhookJob::class, 1);
    Queue::assertPushed(
        ProcessPaymentWebhookJob::class,
        fn (ProcessPaymentWebhookJob $job): bool => $job->eventId === $stuck->id,
    );
});

it('credits a stuck payment exactly once', function (): void {
    $user = User::factory()->specialist()->create();
    app(WalletServiceInterface::class)->createWallet($user);
    $invoice = PaymentInvoice::factory()->create(['user_id' => $user->id, 'amount_tjs' => '50.00']);

    $event = storedWebhookEvent((string) json_encode([
        'invoice_id' => $invoice->id,
        'provider_invoice_id' => 'SP-STUCK',
        'amount_tjs' => '50.00',
        'status' => 'paid',
    ]), now()->subHour());

    $this->artisan('billing:retry-webhook-events')->assertSuccessful();
    $this->artisan('billing:retry-webhook-events')->assertSuccessful();

    expect($event->fresh()->processed_at)->not->toBeNull()
        ->and($invoice->fresh()->status)->toBe(InvoiceStatus::Paid)
        ->and(Wallet::query()->where('user_id', $user->id)->first()->balance_tjs)->toBe('50.00')
        ->and(WalletTransaction::query()->where('user_id', $user->id)->count())->toBe(1);
});

it('does not retry an unusable event forever', function (string $rawBody): void {
    $event = storedWebhookEvent($rawBody, now()->subHour());

    $this->artisan('billing:retry-webhook-events')->assertSuccessful();

    expect($event->fresh()->processed_at)->not->toBeNull()
        ->and(WalletTransaction::query()->count())->toBe(0);
})->with([
    'не JSON' => ['not-json'],
    'инвойса нет' => ['{"invoice_id":"01930000-0000-7000-8000-000000000000","provider_invoice_id":"SP-1","status":"paid"}'],
]);

it('keeps unprocessed events when pruning old ones', function (): void {
    $unprocessed = storedWebhookEvent('{"n":1}', now()->subDays(45));
    $processed = storedWebhookEvent('{"n":2}', now()->subDays(45), now()->subDays(45));

    $this->artisan('billing:prune-webhook-events')->assertSuccessful();

    expect(PaymentWebhookEvent::query()->whereKey($unprocessed->id)->exists())->toBeTrue()
        ->and(PaymentWebhookEvent::query()->whereKey($processed->id)->exists())->toBeFalse();
});
