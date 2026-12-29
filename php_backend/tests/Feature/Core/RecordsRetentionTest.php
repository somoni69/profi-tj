<?php

declare(strict_types=1);

use App\Modules\Auth\Models\User;
use App\Modules\Orders\Models\IdempotencyRecord;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;
use Illuminate\Support\Str;

/*
| Сроки хранения служебных таблиц.
|
| idempotency_records растёт на каждый создающий POST. Команда удаляет
| записи старше срока из config('profi.records.*'); свежие записи не трогаются.
| Архив платёжных вебхуков чистит billing:prune-webhook-events.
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

    expect(IdempotencyRecord::query()->count())->toBe(0);
});

it('prunes outdated webhook bodies in batches and leaves the wallet archive alone', function (): void {
    $event = fn (int $days, bool $processed = true): array => [
        'id' => (string) Str::uuid7(),
        'provider' => 'alif',
        'body_hash' => hash('sha256', Str::random()),
        'raw_body' => '{"phone":"+992900000000"}',
        'processed_at' => $processed ? now()->subDays($days) : null,
        'created_at' => now()->subDays($days),
    ];
    $quarantined = fn (int $days): array => [
        'id' => (string) Str::uuid7(),
        'provider' => 'alif',
        'reason' => 'pending_timeout',
        'raw_body' => '{}',
        'created_at' => now()->subDays($days),
    ];
    $freshEvent = $event(29);
    $unprocessed = $event(31, false);
    $freshRow = $quarantined(6);

    // Больше одной пачки (500).
    foreach (array_chunk(array_map(fn (): array => $event(31), range(1, 501)), 100) as $chunk) {
        DB::table('payment_webhook_events')->insert($chunk);
    }
    DB::table('payment_webhook_events')->insert([$freshEvent, $unprocessed]);
    DB::table('payment_webhook_quarantines')->insert([$quarantined(8), $freshRow]);

    $statements = [];
    DB::listen(function ($query) use (&$statements): void {
        $statements[] = $query->sql;
    });

    $this->artisan('billing:prune-webhook-events')->assertSuccessful();
    $this->artisan('billing:prune-webhook-events')->assertSuccessful();

    expect(DB::table('payment_webhook_events')->pluck('id')->all())
        ->toEqualCanonicalizing([$freshEvent['id'], $unprocessed['id']])
        ->and(DB::table('payment_webhook_quarantines')->pluck('id')->all())->toBe([$freshRow['id']])
        ->and(implode("\n", $statements))->not->toContain('wallet')->not->toContain('payment_invoices');
});

it('prunes webhook bodies without error when the tables are gone', function (): void {
    Schema::drop('payment_webhook_events');
    Schema::drop('payment_webhook_quarantines');

    $this->artisan('billing:prune-webhook-events')->assertSuccessful();
});
