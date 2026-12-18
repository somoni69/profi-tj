<?php

declare(strict_types=1);

use App\Modules\Auth\Models\User;
use App\Modules\Billing\Models\PaymentWebhookEvent;
use App\Modules\Orders\Models\IdempotencyRecord;

/*
| Сроки хранения служебных таблиц.
|
| idempotency_records и payment_webhook_events растут на каждый денежный POST
| и на каждый вебхук — без чистки это бесконечная таблица. Команды удаляют
| записи старше срока из config('profi.records.*'); свежие записи не трогаются.
*/

it('prunes outdated idempotency records and keeps fresh ones', function (): void {
    $user = User::factory()->create();

    $old = IdempotencyRecord::query()->create([
        'user_id' => $user->id,
        'idempotency_key' => hash('sha256', 'orders.bid|old'),
        'operation' => 'orders.bid',
        'fingerprint' => hash('sha256', 'old'),
        'http_status' => 201,
        'response_body' => ['data' => ['id' => 'old']],
        'created_at' => now()->subDays(45),
    ]);

    $fresh = IdempotencyRecord::query()->create([
        'user_id' => $user->id,
        'idempotency_key' => hash('sha256', 'orders.bid|fresh'),
        'operation' => 'orders.bid',
        'fingerprint' => hash('sha256', 'fresh'),
        'http_status' => 201,
        'response_body' => ['data' => ['id' => 'fresh']],
        'created_at' => now()->subDays(2),
    ]);

    $this->artisan('orders:prune-idempotency-records')->assertSuccessful();

    expect(IdempotencyRecord::query()->whereKey($old->id)->exists())->toBeFalse()
        ->and(IdempotencyRecord::query()->whereKey($fresh->id)->exists())->toBeTrue();
});

it('prunes outdated webhook events and keeps fresh ones', function (): void {
    $old = PaymentWebhookEvent::query()->create([
        'provider' => 'smartpay',
        'body_hash' => hash('sha256', 'old-body'),
        'invoice_id' => null,
        'raw_body' => '{}',
        'processed_at' => now()->subDays(45),
        'created_at' => now()->subDays(45),
    ]);

    $fresh = PaymentWebhookEvent::query()->create([
        'provider' => 'smartpay',
        'body_hash' => hash('sha256', 'fresh-body'),
        'invoice_id' => null,
        'raw_body' => '{}',
        'processed_at' => now()->subDay(),
        'created_at' => now()->subDay(),
    ]);

    $this->artisan('billing:prune-webhook-events')->assertSuccessful();

    expect(PaymentWebhookEvent::query()->whereKey($old->id)->exists())->toBeFalse()
        ->and(PaymentWebhookEvent::query()->whereKey($fresh->id)->exists())->toBeTrue();
});

it('is safe to run the prune commands twice', function (): void {
    $user = User::factory()->create();

    IdempotencyRecord::query()->create([
        'user_id' => $user->id,
        'idempotency_key' => hash('sha256', 'orders.bid|old'),
        'operation' => 'orders.bid',
        'fingerprint' => hash('sha256', 'old'),
        'http_status' => 201,
        'response_body' => ['data' => ['id' => 'old']],
        'created_at' => now()->subDays(45),
    ]);

    $this->artisan('orders:prune-idempotency-records')->assertSuccessful();
    $this->artisan('orders:prune-idempotency-records')->assertSuccessful();
    $this->artisan('billing:prune-webhook-events')->assertSuccessful();
    $this->artisan('billing:prune-webhook-events')->assertSuccessful();

    expect(IdempotencyRecord::query()->count())->toBe(0);
});
