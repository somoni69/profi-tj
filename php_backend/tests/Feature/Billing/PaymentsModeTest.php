<?php

declare(strict_types=1);

use App\Modules\Auth\Models\User;
use App\Modules\Billing\Contracts\WalletServiceInterface;
use App\Modules\Billing\Models\PaymentInvoice;
use App\Modules\Billing\Models\Wallet;
use App\Modules\Billing\Models\WalletTransaction;
use Laravel\Sanctum\Sanctum;

beforeEach(function (): void {
    config([
        'profi.payments.providers.smartpay.merchant_id' => 'M-1',
        'profi.payments.providers.smartpay.secret' => 'webhook-secret',
        'profi.payments.providers.smartpay.base_url' => 'https://smartpay.tj',
    ]);

    $this->user = User::factory()->specialist()->create();
    app(WalletServiceInterface::class)->createWallet($this->user);
});

it('не создаёт инвойс в режиме template', function (): void {
    config(['profi.payments.mode' => 'template']);
    Sanctum::actingAs($this->user);

    $this->postJson('/api/v1/wallet/topup', [
        'amount_tjs' => '50.00',
        'provider' => 'smartpay',
    ])->assertStatus(503)
        ->assertJsonPath('message', 'Пополнение временно недоступно.');

    expect(PaymentInvoice::query()->count())->toBe(0)
        ->and(WalletTransaction::query()->count())->toBe(0);
});

it('не зачисляет вебхук в режиме template', function (): void {
    $invoice = PaymentInvoice::factory()->create([
        'user_id' => $this->user->id,
        'provider' => 'smartpay',
        'amount_tjs' => '50.00',
        'status' => 'pending',
    ]);

    config(['profi.payments.mode' => 'template']);

    $payload = [
        'invoice_id' => $invoice->id,
        'provider_invoice_id' => 'SP-template',
        'amount_tjs' => '50.00',
        'status' => 'paid',
    ];
    $body = json_encode($payload, JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES);

    $this->call('POST', '/api/v1/webhooks/payments/smartpay', [], [], [], [
        'CONTENT_TYPE' => 'application/json',
        'HTTP_ACCEPT' => 'application/json',
        'HTTP_X_SIGNATURE' => hash_hmac('sha256', $body, 'webhook-secret'),
    ], $body)->assertStatus(503);

    expect($invoice->fresh()->status->value)->toBe('pending')
        ->and(Wallet::query()->where('user_id', $this->user->id)->first()->balance_tjs)->toBe('0.00')
        ->and(WalletTransaction::query()->count())->toBe(0);
});

it('отвечает 503 в live, если у провайдера нет секрета', function (): void {
    config([
        'profi.payments.mode' => 'live',
        'profi.payments.providers.smartpay.secret' => '',
    ]);
    Sanctum::actingAs($this->user);

    $this->postJson('/api/v1/wallet/topup', [
        'amount_tjs' => '50.00',
        'provider' => 'smartpay',
    ])->assertStatus(503)
        ->assertJsonPath('message', 'Платёжный провайдер не настроен.');

    expect(PaymentInvoice::query()->count())->toBe(0);
});
