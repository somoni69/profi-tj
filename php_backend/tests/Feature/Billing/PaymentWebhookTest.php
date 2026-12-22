<?php

declare(strict_types=1);

use App\Enums\InvoiceStatus;
use App\Enums\WalletTransactionType;
use App\Modules\Auth\Models\User;
use App\Modules\Billing\Contracts\WalletServiceInterface;
use App\Modules\Billing\Jobs\ProcessPaymentWebhookJob;
use App\Modules\Billing\Models\PaymentWebhookEvent;
use App\Modules\Billing\Models\Wallet;
use App\Modules\Billing\Models\WalletTransaction;
use App\Modules\Billing\Models\WebhookQuarantine;
use App\Modules\Billing\Services\PaymentService;
use App\Support\Contracts\PushNotifierInterface;
use Illuminate\Support\Facades\Queue;
use Illuminate\Support\Str;

beforeEach(function () {
    config([
        'profi.payments.providers.smartpay.merchant_id' => 'M-1',
        'profi.payments.providers.smartpay.secret' => 'webhook-secret',
        'profi.payments.providers.alif.secret' => 'alif-secret',
    ]);

    $this->user = User::factory()->specialist()->create();
    app(WalletServiceInterface::class)->createWallet($this->user);

    $this->invoice = app(PaymentService::class)
        ->createTopupInvoice($this->user, '50.00', 'smartpay');

    // Отправка вебхука с точным raw body (подпись считается от него же).
    $this->sendWebhook = function (array $payload, ?string $signature = '__valid__', string $provider = 'smartpay') {
        $body = json_encode($payload, JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES);
        $secret = config("profi.payments.providers.{$provider}.secret") ?? '';
        $headers = [
            'CONTENT_TYPE' => 'application/json',
            'HTTP_ACCEPT' => 'application/json',
        ];

        if ($signature === '__valid__') {
            $headers['HTTP_X_SIGNATURE'] = hash_hmac('sha256', $body, $secret);
        } elseif ($signature !== null) {
            $headers['HTTP_X_SIGNATURE'] = $signature;
        }

        return $this->call('POST', "/api/v1/webhooks/payments/{$provider}", [], [], [], $headers, $body);
    };

    $this->payload = fn (array $overrides = []): array => array_merge([
        'invoice_id' => $this->invoice->id,
        'provider_invoice_id' => 'SP-'.Str::uuid7()->toString(),
        'amount_tjs' => '50.00',
        'status' => 'paid',
    ], $overrides);
});

it('credits the wallet on a valid signed webhook', function () {
    $payload = ($this->payload)();

    ($this->sendWebhook)($payload)->assertOk();

    $invoice = $this->invoice->fresh();
    expect($invoice->status)->toBe(InvoiceStatus::Paid)
        ->and($invoice->paid_at)->not->toBeNull()
        ->and($invoice->provider_invoice_id)->toBe($payload['provider_invoice_id']);

    $wallet = Wallet::query()->where('user_id', $this->user->id)->first();
    expect($wallet->balance_tjs)->toBe('50.00')
        ->and($wallet->bonus_balance_tjs)->toBe('0.00');

    $tx = WalletTransaction::query()->where('user_id', $this->user->id)->sole();
    expect($tx->type)->toBe(WalletTransactionType::Topup)
        ->and($tx->amount_tjs)->toBe('50.00')
        ->and($tx->balance_type->value)->toBe('real')
        ->and($tx->balance_after_tjs)->toBe('50.00')
        ->and($tx->reference_type)->toBe('payment_invoice')
        ->and($tx->reference_id)->toBe($invoice->id);
});

it('pushes topup_credited after a successful webhook', function () {
    $fake = new class implements PushNotifierInterface
    {
        /** @var list<array{user_id: string, title: string, body: string, data: array<string, mixed>}> */
        public array $sent = [];

        public function send(User $user, string $title, string $body, array $data = []): void
        {
            $this->sent[] = ['user_id' => $user->id, 'title' => $title, 'body' => $body, 'data' => $data];
        }
    };
    $this->app->instance(PushNotifierInterface::class, $fake);

    ($this->sendWebhook)(($this->payload)())->assertOk();

    expect($fake->sent)->toHaveCount(1)
        ->and($fake->sent[0]['user_id'])->toBe($this->user->id)
        ->and($fake->sent[0]['data']['type'])->toBe('topup_credited')
        ->and($fake->sent[0]['data']['invoice_id'])->toBe($this->invoice->id)
        ->and($fake->sent[0]['body'])->toContain('50.00');
});

it('does not push on a failed webhook', function () {
    $fake = new class implements PushNotifierInterface
    {
        /** @var list<array<string, mixed>> */
        public array $sent = [];

        public function send(User $user, string $title, string $body, array $data = []): void
        {
            $this->sent[] = ['user_id' => $user->id];
        }
    };
    $this->app->instance(PushNotifierInterface::class, $fake);

    ($this->sendWebhook)(($this->payload)(['status' => 'failed']))->assertOk();

    expect($fake->sent)->toBe([]);
});

it('rejects an invalid signature with 403 and changes nothing', function () {
    ($this->sendWebhook)(($this->payload)(), 'deadbeef')->assertForbidden();

    expect($this->invoice->fresh()->status)->toBe(InvoiceStatus::Pending)
        ->and(Wallet::query()->where('user_id', $this->user->id)->first()->balance_tjs)->toBe('0.00')
        ->and(WalletTransaction::query()->count())->toBe(0);
});

it('rejects a missing signature header with 403', function () {
    ($this->sendWebhook)(($this->payload)(), null)->assertForbidden();

    expect(WalletTransaction::query()->count())->toBe(0);
});

it('rejects a signature computed over a different body with 403', function () {
    $payload = ($this->payload)();
    $signature = hash_hmac('sha256', json_encode(['other' => 'body']), 'webhook-secret');

    ($this->sendWebhook)($payload, $signature)->assertForbidden();
});

it('is idempotent: repeated webhook does not credit twice', function () {
    $payload = ($this->payload)();

    ($this->sendWebhook)($payload)->assertOk();
    ($this->sendWebhook)($payload)->assertOk();

    expect(WalletTransaction::query()->count())->toBe(1)
        ->and(Wallet::query()->where('user_id', $this->user->id)->first()->balance_tjs)->toBe('50.00');
});

it('is idempotent even with a different provider_invoice_id on a paid invoice', function () {
    ($this->sendWebhook)(($this->payload)())->assertOk();
    ($this->sendWebhook)(($this->payload)(['provider_invoice_id' => 'SP-OTHER']))->assertOk();

    expect(WalletTransaction::query()->count())->toBe(1)
        ->and($this->invoice->fresh()->provider_invoice_id)->not->toBe('SP-OTHER');
});

it('does not credit the same provider payment against a second invoice', function () {
    $payload = ($this->payload)();
    ($this->sendWebhook)($payload)->assertOk();

    $second = app(PaymentService::class)->createTopupInvoice($this->user, '50.00', 'smartpay');
    ($this->sendWebhook)(($this->payload)([
        'invoice_id' => $second->id,
        'provider_invoice_id' => $payload['provider_invoice_id'],
    ]))->assertOk();

    expect(WalletTransaction::query()->count())->toBe(1)
        ->and($second->fresh()->status)->toBe(InvoiceStatus::Pending)
        ->and(Wallet::query()->where('user_id', $this->user->id)->first()->balance_tjs)->toBe('50.00')
        // Платёж не теряется молча: ждёт ручной сверки.
        ->and(WebhookQuarantine::query()->where('invoice_id', $second->id)->count())->toBe(1);
});

it('rejects amount mismatch with 422 and keeps invoice pending', function () {
    ($this->sendWebhook)(($this->payload)(['amount_tjs' => '49.00']))
        ->assertStatus(422)
        ->assertJsonValidationErrors(['amount_tjs']);

    expect($this->invoice->fresh()->status)->toBe(InvoiceStatus::Pending)
        ->and(WalletTransaction::query()->count())->toBe(0);
});

it('accepts equivalent decimal representations of the amount', function () {
    ($this->sendWebhook)(($this->payload)(['amount_tjs' => '50']))->assertOk();

    expect(WalletTransaction::query()->count())->toBe(1);
});

it('returns 404 for unknown provider', function () {
    ($this->sendWebhook)(($this->payload)(), '__valid__', 'paypal')->assertNotFound();
});

it('returns 404 for unknown invoice', function () {
    ($this->sendWebhook)(($this->payload)(['invoice_id' => (string) Str::uuid7()]))->assertNotFound();
});

it('returns 404 when invoice belongs to another provider', function () {
    ($this->sendWebhook)(($this->payload)(), '__valid__', 'alif')->assertNotFound();

    expect($this->invoice->fresh()->status)->toBe(InvoiceStatus::Pending);
});

it('marks invoice failed without crediting on failed status', function () {
    ($this->sendWebhook)(($this->payload)(['status' => 'failed']))->assertOk();

    expect($this->invoice->fresh()->status)->toBe(InvoiceStatus::Failed)
        ->and(WalletTransaction::query()->count())->toBe(0)
        ->and(Wallet::query()->where('user_id', $this->user->id)->first()->balance_tjs)->toBe('0.00');
});

it('marks invoice cancelled without crediting on cancelled status', function () {
    ($this->sendWebhook)(($this->payload)(['status' => 'cancelled']))->assertOk();

    expect($this->invoice->fresh()->status)->toBe(InvoiceStatus::Cancelled)
        ->and(WalletTransaction::query()->count())->toBe(0);
});

it('rejects unknown payment status with 422', function () {
    ($this->sendWebhook)(($this->payload)(['status' => 'refunded']))
        ->assertStatus(422)
        ->assertJsonValidationErrors(['status']);
});

it('rejects malformed payloads with 422', function () {
    ($this->sendWebhook)(['invoice_id' => $this->invoice->id])->assertStatus(422);

    $body = 'not-json';
    $this->call('POST', '/api/v1/webhooks/payments/smartpay', [], [], [], [
        'CONTENT_TYPE' => 'application/json',
        'HTTP_ACCEPT' => 'application/json',
        'HTTP_X_SIGNATURE' => hash_hmac('sha256', $body, 'webhook-secret'),
    ], $body)->assertStatus(422);
});

it('stores a signed webhook and credits the wallet when the job runs', function () {
    Queue::fake();

    ($this->sendWebhook)(($this->payload)())
        ->assertOk()
        ->assertJsonPath('data.status', 'pending');

    expect(Wallet::query()->where('user_id', $this->user->id)->first()->balance_tjs)->toBe('0.00')
        ->and(PaymentWebhookEvent::query()->count())->toBe(1);

    $job = Queue::pushed(ProcessPaymentWebhookJob::class)->first();
    expect($job)->toBeInstanceOf(ProcessPaymentWebhookJob::class);

    $job->handle(app(PaymentService::class));
    $job->handle(app(PaymentService::class));

    expect($this->invoice->fresh()->status)->toBe(InvoiceStatus::Paid)
        ->and(Wallet::query()->where('user_id', $this->user->id)->first()->balance_tjs)->toBe('50.00')
        ->and(WalletTransaction::query()->count())->toBe(1);
});

it('rejects an unsigned malformed body with 403 before parsing', function () {
    $this->call('POST', '/api/v1/webhooks/payments/smartpay', [], [], [], [
        'CONTENT_TYPE' => 'application/json',
        'HTTP_ACCEPT' => 'application/json',
    ], '{not json')->assertForbidden();

    expect($this->invoice->fresh()->status)->toBe(InvoiceStatus::Pending)
        ->and(WalletTransaction::query()->count())->toBe(0);
});

it('credits a success webhook after a failed attempt on the same invoice', function () {
    ($this->sendWebhook)(($this->payload)(['status' => 'failed', 'provider_invoice_id' => 'SP-FAIL']))
        ->assertOk();

    ($this->sendWebhook)(($this->payload)(['status' => 'paid', 'provider_invoice_id' => 'SP-OK']))
        ->assertOk();

    expect($this->invoice->fresh()->status)->toBe(InvoiceStatus::Paid)
        ->and($this->invoice->fresh()->provider_invoice_id)->toBe('SP-OK')
        ->and(Wallet::query()->where('user_id', $this->user->id)->first()->balance_tjs)->toBe('50.00')
        ->and(WalletTransaction::query()->count())->toBe(1);
});

it('does not revert a paid invoice when a later webhook says failed', function () {
    ($this->sendWebhook)(($this->payload)(['provider_invoice_id' => 'SP-OK']))->assertOk();
    ($this->sendWebhook)(($this->payload)([
        'status' => 'failed',
        'provider_invoice_id' => 'SP-OK',
    ]))->assertOk();

    expect($this->invoice->fresh()->status)->toBe(InvoiceStatus::Paid)
        ->and(Wallet::query()->where('user_id', $this->user->id)->first()->balance_tjs)->toBe('50.00');
});
