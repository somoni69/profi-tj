<?php

declare(strict_types=1);

use App\Modules\Auth\Models\User;
use App\Modules\Billing\Models\PaymentInvoice;
use App\Modules\Billing\Models\Wallet;
use App\Modules\Billing\Models\WalletTransaction;
use Illuminate\Support\Facades\Http;
use Laravel\Sanctum\Sanctum;

beforeEach(function () {
    config([
        'profi.payments.providers.smartpay.merchant_id' => 'M-1',
        'profi.payments.providers.smartpay.secret' => 'topup-secret',
    ]);

    $this->user = User::factory()->specialist()->create();
});

it('requires authentication for wallet endpoints', function () {
    $this->getJson('/api/v1/wallet')->assertUnauthorized();
    $this->postJson('/api/v1/wallet/topup', [])->assertUnauthorized();
});

it('returns balances and paginated ledger history', function () {
    Wallet::factory()->create([
        'user_id' => $this->user->id,
        'balance_tjs' => '20.00',
        'bonus_balance_tjs' => '100.00',
    ]);
    WalletTransaction::factory()->count(2)->create(['user_id' => $this->user->id]);

    Sanctum::actingAs($this->user);

    $response = $this->getJson('/api/v1/wallet')->assertOk();

    $response->assertJsonPath('data.balance_tjs', '20.00')
        ->assertJsonPath('data.bonus_balance_tjs', '100.00')
        ->assertJsonCount(2, 'data.transactions.data')
        ->assertJsonStructure([
            'data' => [
                'balance_tjs',
                'bonus_balance_tjs',
                'transactions' => [
                    'data' => [[
                        'id', 'type', 'amount_tjs', 'balance_type',
                        'balance_after_tjs', 'description', 'created_at',
                    ]],
                    'links',
                    'meta',
                ],
            ],
        ]);

    $row = $response->json('data.transactions.data.0');
    expect($row['amount_tjs'])->toBeString()
        ->and($row['id'])->toBeUuidV7()
        ->and($row['created_at'])->toBeString();
});

it('creates an empty wallet on first GET /wallet', function () {
    Sanctum::actingAs($this->user);

    $this->getJson('/api/v1/wallet')
        ->assertOk()
        ->assertJsonPath('data.balance_tjs', '0.00')
        ->assertJsonPath('data.bonus_balance_tjs', '0.00')
        ->assertJsonCount(0, 'data.transactions.data');

    expect(Wallet::query()->where('user_id', $this->user->id)->exists())->toBeTrue();
});

it('paginates transactions with 20 per page', function () {
    Wallet::factory()->create(['user_id' => $this->user->id]);
    WalletTransaction::factory()->count(25)->create(['user_id' => $this->user->id]);

    Sanctum::actingAs($this->user);

    $this->getJson('/api/v1/wallet')
        ->assertOk()
        ->assertJsonCount(20, 'data.transactions.data')
        ->assertJsonPath('data.transactions.meta.total', 25)
        ->assertJsonPath('data.transactions.meta.per_page', 20)
        ->assertJsonPath('data.transactions.meta.last_page', 2);
});

it('returns the ledger as the standard pagination envelope (api-contract)', function () {
    Wallet::factory()->create(['user_id' => $this->user->id]);
    WalletTransaction::factory()->count(3)->create(['user_id' => $this->user->id]);

    Sanctum::actingAs($this->user);

    $response = $this->getJson('/api/v1/wallet')->assertOk();

    // Контракт: GET /wallet → {data: {balance_tjs, bonus_balance_tjs,
    // transactions: {data: [...], links: {...}, meta: {...}}}}.
    $response->assertJsonStructure([
        'data' => [
            'balance_tjs',
            'bonus_balance_tjs',
            'transactions' => [
                'data' => [[
                    'id', 'type', 'amount_tjs', 'balance_type',
                    'balance_after_tjs', 'description', 'created_at',
                ]],
                'links' => ['first', 'last', 'prev', 'next'],
                'meta' => ['current_page', 'last_page', 'per_page', 'total'],
            ],
        ],
    ]);

    expect($response->json('data.transactions.meta.per_page'))->toBe(20)
        ->and($response->json('data.transactions.meta.total'))->toBe(3)
        ->and($response->json('data.transactions.meta.current_page'))->toBe(1)
        ->and($response->json('data.transactions.data'))->toHaveCount(3);
});

it('scopes the Idempotency-Key fingerprint to the operation', function () {
    Sanctum::actingAs($this->user);

    $this->postJson('/api/v1/wallet/topup', [
        'amount_tjs' => '50.00',
        'provider' => 'smartpay',
    ], ['Idempotency-Key' => 'topup-key-op'])->assertCreated();

    // Ключ уникален на операцию (endpoint+method) — в отпечаток входит её имя.
    expect(PaymentInvoice::query()->first()->idempotency_fingerprint)
        ->toBe(hash('sha256', 'wallet.topup|smartpay|50.00'));
});

it('creates a pending invoice with signed checkout url', function () {
    Http::fake();
    Sanctum::actingAs($this->user);

    $response = $this->postJson('/api/v1/wallet/topup', [
        'amount_tjs' => '50.00',
        'provider' => 'smartpay',
    ])->assertCreated();

    $invoiceId = $response->json('data.invoice_id');

    expect($invoiceId)->toBeUuidV7()
        ->and($response->json('data.amount_tjs'))->toBe('50.00')
        ->and($response->json('data.checkout_url'))->toContain('https://smartpay.tj/payment/checkout')
        ->and($response->json('data.checkout_url'))->toContain('invoice_id='.$invoiceId);

    $invoice = PaymentInvoice::query()->find($invoiceId);
    expect($invoice->status->value)->toBe('pending')
        ->and($invoice->provider)->toBe('smartpay')
        ->and($invoice->amount_tjs)->toBe('50.00')
        ->and($invoice->user_id)->toBe($this->user->id)
        ->and($invoice->checkout_url)->toBe($response->json('data.checkout_url'));

    // Адаптеры только строят URL — внешних HTTP-вызовов нет.
    Http::assertNothingSent();
});

it('normalizes numeric amounts to decimal strings', function () {
    Sanctum::actingAs($this->user);

    $this->postJson('/api/v1/wallet/topup', ['amount_tjs' => 50, 'provider' => 'alif'])
        ->assertCreated()
        ->assertJsonPath('data.amount_tjs', '50.00');
});

it('rejects topups below the 10 TJS minimum', function (string $amount) {
    Sanctum::actingAs($this->user);

    $this->postJson('/api/v1/wallet/topup', ['amount_tjs' => $amount, 'provider' => 'smartpay'])
        ->assertStatus(422)
        ->assertJsonValidationErrors(['amount_tjs']);

    expect(PaymentInvoice::query()->count())->toBe(0);
})->with(['5.00', '9.99', '0', '-10.00']);

it('accepts exactly the minimum topup', function () {
    Sanctum::actingAs($this->user);

    $this->postJson('/api/v1/wallet/topup', ['amount_tjs' => '10.00', 'provider' => 'smartpay'])
        ->assertCreated();
});

it('rejects unknown providers and missing fields', function () {
    Sanctum::actingAs($this->user);

    $this->postJson('/api/v1/wallet/topup', ['amount_tjs' => '50.00', 'provider' => 'paypal'])
        ->assertStatus(422)
        ->assertJsonValidationErrors(['provider']);

    $this->postJson('/api/v1/wallet/topup', ['provider' => 'smartpay'])
        ->assertStatus(422)
        ->assertJsonValidationErrors(['amount_tjs']);

    $this->postJson('/api/v1/wallet/topup', ['amount_tjs' => '50.00'])
        ->assertStatus(422)
        ->assertJsonValidationErrors(['provider']);
});

it('replays a topup with the same Idempotency-Key and rejects a different payload', function () {
    Sanctum::actingAs($this->user);

    $headers = ['Idempotency-Key' => 'topup-key-01'];
    $first = $this->postJson('/api/v1/wallet/topup', [
        'amount_tjs' => '50.00',
        'provider' => 'smartpay',
    ], $headers)->assertCreated();

    $second = $this->postJson('/api/v1/wallet/topup', [
        'amount_tjs' => '50.00',
        'provider' => 'smartpay',
    ], $headers)->assertCreated();

    expect($second->json('data.invoice_id'))->toBe($first->json('data.invoice_id'))
        ->and(PaymentInvoice::query()->count())->toBe(1);

    $this->postJson('/api/v1/wallet/topup', [
        'amount_tjs' => '80.00',
        'provider' => 'smartpay',
    ], $headers)->assertStatus(422)
        ->assertJsonValidationErrors(['Idempotency-Key']);

    expect(PaymentInvoice::query()->count())->toBe(1);
});

it('rejects a malformed Idempotency-Key', function () {
    Sanctum::actingAs($this->user);

    $this->postJson('/api/v1/wallet/topup', [
        'amount_tjs' => '50.00',
        'provider' => 'smartpay',
    ], ['Idempotency-Key' => 'short'])->assertStatus(422)
        ->assertJsonValidationErrors(['idempotency_key']);

    expect(PaymentInvoice::query()->count())->toBe(0);
});

it('rejects topup above the decimal(10,2) limit (M4)', function () {
    Sanctum::actingAs($this->user);

    $this->postJson('/api/v1/wallet/topup', ['amount_tjs' => '100000000.00', 'provider' => 'smartpay'])
        ->assertStatus(422)
        ->assertJsonValidationErrors(['amount_tjs']);
});
