<?php

declare(strict_types=1);

use App\Modules\Auth\Models\User;
use App\Modules\Billing\Contracts\WalletServiceInterface;
use App\Modules\Billing\Models\Wallet;
use App\Modules\Billing\Models\WebhookQuarantine;
use App\Modules\Billing\Services\PaymentService;
use Illuminate\Support\Str;

/*
| M1–M3 (аудит 27.11.2026): карантин подозрительных вебхуков (4xx провайдеры
| не ретраят — платёж нельзя потерять молча), replay-окно по timestamp,
| аномалия повторного платежа по оплаченному инвойсу.
*/

beforeEach(function () {
    config([
        'profi.payments.providers.smartpay.merchant_id' => 'M-1',
        'profi.payments.providers.smartpay.secret' => 'webhook-secret',
    ]);

    $this->user = User::factory()->specialist()->create();
    app(WalletServiceInterface::class)->createWallet($this->user);

    $this->invoice = app(PaymentService::class)
        ->createTopupInvoice($this->user, '50.00', 'smartpay');

    $this->sendWebhook = function (array $payload) {
        $body = json_encode($payload, JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES);

        return $this->call('POST', '/api/v1/webhooks/payments/smartpay', [], [], [], [
            'CONTENT_TYPE' => 'application/json',
            'HTTP_ACCEPT' => 'application/json',
            'HTTP_X_SIGNATURE' => hash_hmac('sha256', $body, 'webhook-secret'),
        ], $body);
    };

    $this->payload = fn (array $overrides = []): array => array_merge([
        'invoice_id' => $this->invoice->id,
        'provider_invoice_id' => 'SP-'.Str::uuid7()->toString(),
        'amount_tjs' => '50.00',
        'status' => 'paid',
    ], $overrides);
});

it('quarantines a payment for a deleted account and keeps the invoice pending', function () {
    $this->user->delete();

    ($this->sendWebhook)(($this->payload)())
        ->assertOk()
        ->assertJsonPath('data.status', 'pending');

    $q = WebhookQuarantine::query()->first();
    expect($q)->not->toBeNull()
        ->and($q->reason)->toContain('удалённого аккаунта')
        ->and($q->invoice_id)->toBe($this->invoice->id);

    $wallet = Wallet::query()->where('user_id', $this->user->id)->first();
    expect($wallet->balance_tjs)->toBe('0.00');
});

it('quarantines amount mismatch for manual reconciliation (M2)', function () {
    ($this->sendWebhook)(($this->payload)(['amount_tjs' => '49.00']))->assertStatus(422);

    $q = WebhookQuarantine::query()->first();
    expect($q)->not->toBeNull()
        ->and($q->reason)->toContain('Сумма')
        ->and($q->invoice_id)->toBe($this->invoice->id)
        ->and($q->raw_body)->toContain($this->invoice->id);
});

it('quarantines an unknown payment status (M2)', function () {
    ($this->sendWebhook)(($this->payload)(['status' => 'weird_status']))->assertStatus(422);

    expect(WebhookQuarantine::query()->count())->toBe(1)
        ->and(WebhookQuarantine::query()->first()->reason)->toContain('weird_status');
});

it('rejects a stale timestamp outside the tolerance window (M3)', function () {
    ($this->sendWebhook)(($this->payload)(['timestamp' => time() - 400]))->assertStatus(422);

    expect(WebhookQuarantine::query()->count())->toBe(1)
        ->and(Wallet::query()->where('user_id', $this->user->id)->first()->balance_tjs)->toBe('0.00');

    // Свежий timestamp — проходит.
    ($this->sendWebhook)(($this->payload)(['timestamp' => time()]))->assertOk();
});

it('quarantines a second payment on an already paid invoice (M1)', function () {
    ($this->sendWebhook)(($this->payload)(['provider_invoice_id' => 'SP-FIRST']))->assertOk();
    ($this->sendWebhook)(($this->payload)(['provider_invoice_id' => 'SP-SECOND']))->assertOk();

    // Деньги зачислены ровно один раз, аномалия сохранена для сверки.
    expect(Wallet::query()->where('user_id', $this->user->id)->first()->balance_tjs)->toBe('50.00')
        ->and(WebhookQuarantine::query()->count())->toBe(1)
        ->and(WebhookQuarantine::query()->first()->provider_invoice_id)->toBe('SP-SECOND')
        ->and(WebhookQuarantine::query()->first()->reason)->toContain('Повторный платёж');
});
