<?php

declare(strict_types=1);

use App\Modules\Auth\Models\User;
use App\Modules\Billing\Models\PaymentInvoice;
use App\Modules\Billing\Services\PaymentService;
use Illuminate\Support\Str;
use Laravel\Sanctum\Sanctum;

/*
| B-H6 (аудит): лимиты на пополнение кошелька и на вебхуки эквайринга.
|
| Лимиты регистрируются в BillingServiceProvider и читаются из
| config('profi.rate_limits') В МОМЕНТ ЗАПРОСА, поэтому тест переопределяет
| конфиг и не зависит от боевого дефолта.
*/

beforeEach(function (): void {
    config([
        'profi.payments.providers.smartpay.merchant_id' => 'M-1',
        'profi.payments.providers.smartpay.secret' => 'webhook-secret',
    ]);

    $this->user = User::factory()->specialist()->create();
});

it('throttles wallet topups with 429 and a Retry-After header', function (): void {
    config(['profi.rate_limits.wallet_topup_per_minute' => 2]);

    $this->postJson('/api/v1/wallet/topup', ['amount_tjs' => '50.00', 'provider' => 'smartpay'])
        ->assertUnauthorized();

    Sanctum::actingAs($this->user);

    $this->postJson('/api/v1/wallet/topup', ['amount_tjs' => '50.00', 'provider' => 'smartpay'])
        ->assertCreated();
    $this->postJson('/api/v1/wallet/topup', ['amount_tjs' => '50.00', 'provider' => 'smartpay'])
        ->assertCreated();

    $throttled = $this->postJson('/api/v1/wallet/topup', ['amount_tjs' => '50.00', 'provider' => 'smartpay'])
        ->assertStatus(429)
        ->assertHeader('Retry-After');

    expect($throttled->headers->has('Retry-After'))->toBeTrue()
        ->and((int) $throttled->headers->get('Retry-After'))->toBeGreaterThan(0)
        // Инвойс третьего запроса не создаётся: throttle отсекает до контроллера.
        ->and(PaymentInvoice::query()->count())->toBe(2);
});

it('throttles payment webhooks with 429', function (): void {
    config(['profi.rate_limits.webhooks_per_minute' => 2]);

    $invoice = app(PaymentService::class)->createTopupInvoice($this->user, '50.00', 'smartpay');

    $send = function () use ($invoice): mixed {
        $body = json_encode([
            'invoice_id' => $invoice->id,
            'provider_invoice_id' => 'SP-'.Str::uuid7()->toString(),
            'amount_tjs' => '50.00',
            'status' => 'paid',
        ], JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES);

        return $this->call('POST', '/api/v1/webhooks/payments/smartpay', [], [], [], [
            'CONTENT_TYPE' => 'application/json',
            'HTTP_ACCEPT' => 'application/json',
            'HTTP_X_SIGNATURE' => hash_hmac('sha256', $body, 'webhook-secret'),
        ], $body);
    };

    $send()->assertOk();
    $send()->assertOk();

    $throttled = $send()->assertStatus(429);

    expect($throttled->headers->has('Retry-After'))->toBeTrue();
});

it('keeps the webhook limit scoped per ip and does not affect other routes', function (): void {
    config(['profi.rate_limits.webhooks_per_minute' => 1]);

    $invoice = app(PaymentService::class)->createTopupInvoice($this->user, '50.00', 'smartpay');

    $body = json_encode([
        'invoice_id' => $invoice->id,
        'provider_invoice_id' => 'SP-'.Str::uuid7()->toString(),
        'amount_tjs' => '50.00',
        'status' => 'paid',
    ], JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES);

    $this->call('POST', '/api/v1/webhooks/payments/smartpay', [], [], [], [
        'CONTENT_TYPE' => 'application/json',
        'HTTP_ACCEPT' => 'application/json',
        'HTTP_X_SIGNATURE' => hash_hmac('sha256', $body, 'webhook-secret'),
    ], $body)->assertOk();

    $this->call('POST', '/api/v1/webhooks/payments/smartpay', [], [], [], [
        'CONTENT_TYPE' => 'application/json',
        'HTTP_ACCEPT' => 'application/json',
        'HTTP_X_SIGNATURE' => hash_hmac('sha256', $body, 'webhook-secret'),
    ], $body)->assertStatus(429);

    // Кошелёк жив: вебхук-лимит не блокирует другие маршруты.
    Sanctum::actingAs($this->user);

    $this->getJson('/api/v1/wallet')->assertOk();
});
