<?php

declare(strict_types=1);

use App\Modules\Auth\Models\User;
use App\Modules\Billing\Contracts\WalletServiceInterface;
use App\Modules\Billing\Models\Wallet;
use App\Modules\Billing\Models\WebhookQuarantine;
use App\Modules\Billing\Services\PaymentService;
use App\Modules\Billing\Services\WebhookQuarantinePruner;
use Illuminate\Support\Str;

/*
| B-L3: карантин платёжных вебхуков не должен расти бесконечно —
| TTL (протухшие записи) + лимит строк (удаляются самые старые).
| Очистка идемпотентна и не должна ронять обработку платежа.
*/

function quarantineRow(string $createdAt = 'now', string $reason = 'test'): WebhookQuarantine
{
    $row = WebhookQuarantine::query()->create([
        'provider' => 'smartpay',
        'invoice_id' => null,
        'provider_invoice_id' => 'SP-'.Str::uuid7()->toString(),
        'reason' => $reason,
        'raw_body' => '{}',
    ]);

    if ($createdAt !== 'now') {
        $row->forceFill(['created_at' => $createdAt, 'updated_at' => $createdAt])->save();
    }

    return $row;
}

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

it('deletes quarantine rows older than the TTL', function () {
    $expired = quarantineRow(createdAt: now()->subDays(10)->toDateTimeString());
    $fresh = quarantineRow();

    $deleted = app(WebhookQuarantinePruner::class)->prune();

    expect($deleted)->toBe(1)
        ->and(WebhookQuarantine::query()->count())->toBe(1)
        ->and(WebhookQuarantine::query()->first()->id)->toBe($fresh->id)
        ->and(WebhookQuarantine::query()->whereKey($expired->id)->exists())->toBeFalse();
});

it('takes the TTL from config and keeps rows inside the window', function () {
    config(['profi.payments.webhook_quarantine_ttl_hours' => 1]);

    $expired = quarantineRow(createdAt: now()->subHours(2)->toDateTimeString());
    $fresh = quarantineRow(createdAt: now()->subMinutes(30)->toDateTimeString());

    $deleted = app(WebhookQuarantinePruner::class)->prune();

    expect($deleted)->toBe(1)
        ->and(WebhookQuarantine::query()->count())->toBe(1)
        ->and(WebhookQuarantine::query()->first()->id)->toBe($fresh->id)
        ->and(WebhookQuarantine::query()->whereKey($expired->id)->exists())->toBeFalse();
});

it('keeps the newest rows when the row limit is exceeded', function () {
    config(['profi.payments.webhook_quarantine_max_rows' => 3]);

    $rows = collect(range(1, 5))->map(fn (int $i): WebhookQuarantine => quarantineRow(
        createdAt: now()->subMinutes(10 - $i)->toDateTimeString(),
    ));

    $deleted = app(WebhookQuarantinePruner::class)->prune();

    expect($deleted)->toBe(2)
        ->and(WebhookQuarantine::query()->count())->toBe(3)
        ->and(WebhookQuarantine::query()->orderBy('created_at')->pluck('id')->all())
        ->toBe($rows->slice(2)->pluck('id')->all());
});

it('is idempotent — a second cleanup removes nothing', function () {
    quarantineRow(createdAt: now()->subDays(10)->toDateTimeString());
    quarantineRow();

    $pruner = app(WebhookQuarantinePruner::class);

    expect($pruner->prune())->toBe(1)
        ->and($pruner->prune())->toBe(0)
        ->and(WebhookQuarantine::query()->count())->toBe(1);
});

it('cleans up expired rows during the webhook flow', function () {
    $expired = quarantineRow(createdAt: now()->subDays(10)->toDateTimeString());

    // Сумма не совпадает → карантин новой строки + чистка протухшей.
    ($this->sendWebhook)(($this->payload)(['amount_tjs' => '49.00']))->assertStatus(422);

    expect(WebhookQuarantine::query()->count())->toBe(1)
        ->and(WebhookQuarantine::query()->whereKey($expired->id)->exists())->toBeFalse()
        ->and(WebhookQuarantine::query()->first()->reason)->toContain('Сумма');
});

it('does not break the payment flow when the cleanup fails', function () {
    app()->instance(WebhookQuarantinePruner::class, new class extends WebhookQuarantinePruner
    {
        public function prune(): int
        {
            throw new RuntimeException('cleanup failed');
        }
    });

    ($this->sendWebhook)(($this->payload)())->assertOk();

    // Платёж зачислен, несмотря на упавшую очистку.
    expect(Wallet::query()->where('user_id', $this->user->id)->first()->balance_tjs)->toBe('50.00');
});

it('prunes through the console command', function () {
    quarantineRow(createdAt: now()->subDays(10)->toDateTimeString());

    $this->artisan('billing:prune-webhook-quarantine')->assertSuccessful();

    expect(WebhookQuarantine::query()->count())->toBe(0);
});
