<?php

declare(strict_types=1);

use App\Enums\BidStatus;
use App\Modules\Auth\Models\User;
use App\Modules\Billing\Contracts\WalletServiceInterface;
use App\Modules\Billing\Models\Wallet;
use App\Modules\Catalog\Models\Category;
use App\Modules\Catalog\Models\City;
use App\Modules\Orders\Models\IdempotencyRecord;
use App\Modules\Orders\Models\Order;
use App\Modules\Orders\Models\OrderBid;
use App\Modules\Specialist\Models\SpecialistService;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Queue;
use Illuminate\Support\Facades\Schema;
use Illuminate\Support\Str;
use Tests\Feature\Specialist\Support\CreatesMasters;

/*
| B-L5c: Idempotency-Key уникален В ПАРЕ С ОПЕРАЦИЕЙ. Один и тот же ключ на
| POST /orders/{id}/bids и на POST /orders/{id}/open-contact — две разные
| операции: вторая не должна превращаться в 422. Внутри одной операции
| поведение прежнее: тот же ключ + тот же payload → replay, другой payload → 422.
*/

beforeEach(function () {
    Queue::fake();

    $this->client = User::factory()->create();
    $this->category = Category::factory()->create([
        'lead_price_tjs' => '5.00',
        'contact_open_price_tjs' => '10.00',
    ]);
    $this->order = Order::factory()->create([
        'client_id' => $this->client->id,
        'category_id' => $this->category->id,
        'city_id' => City::factory()->create()->id,
        'title' => 'Починить стиральную машину',
    ]);
    $this->master = CreatesMasters::make()->user;
    SpecialistService::factory()->create([
        'user_id' => $this->master->id,
        'category_id' => $this->category->id,
    ]);

    app(WalletServiceInterface::class)->creditTopup($this->master, '100.00', (string) Str::uuid7(), 'test');
});

it('accepts the same idempotency key on different operations', function () {
    $headers = ['Idempotency-Key' => 'shared-key-0001'];

    $this->actingAs($this->master, 'sanctum')
        ->postJson('/api/v1/orders/'.$this->order->id.'/bids', ['message' => 'Приеду сегодня'], $headers)
        ->assertCreated()
        ->assertHeader('Idempotent-Replay', 'false');

    $bid = OrderBid::query()->sole();

    // Тот же ключ на другой операции — новая операция, а не 422.
    $this->actingAs($this->client, 'sanctum')
        ->postJson('/api/v1/orders/'.$this->order->id.'/open-contact', ['bid_id' => $bid->id], $headers)
        ->assertOk()
        ->assertHeader('Idempotent-Replay', 'false')
        ->assertJsonPath('data.status', 'contacts_exchanged');

    expect($bid->refresh()->status)->toBe(BidStatus::ContactsExchanged)
        // Обе операции записаны, каждая своей строкой.
        ->and(IdempotencyRecord::query()->count())->toBe(2)
        // Списано: лид за отклик (5.00) + открытие контакта (10.00).
        ->and(Wallet::query()->where('user_id', $this->master->id)->first()->balance_tjs)->toBe('85.00');
});

it('stores a separate idempotency record per operation', function () {
    $headers = ['Idempotency-Key' => 'shared-key-0002'];

    $this->actingAs($this->master, 'sanctum')
        ->postJson('/api/v1/orders/'.$this->order->id.'/bids', ['message' => 'Приеду сегодня'], $headers)
        ->assertCreated();

    $bid = OrderBid::query()->sole();

    $this->actingAs($this->client, 'sanctum')
        ->postJson('/api/v1/orders/'.$this->order->id.'/open-contact', ['bid_id' => $bid->id], $headers)
        ->assertOk();

    $keys = IdempotencyRecord::query()->pluck('idempotency_key')->all();

    expect($keys)->toHaveCount(2)
        ->and(array_unique($keys))->toHaveCount(2);
});

it('replays the same key on the same operation without charging twice', function () {
    $headers = ['Idempotency-Key' => 'contact-key-0003'];

    $bid = OrderBid::factory()->create([
        'order_id' => $this->order->id,
        'specialist_id' => $this->master->id,
        'status' => BidStatus::Sent,
    ]);

    $first = $this->actingAs($this->client, 'sanctum')
        ->postJson('/api/v1/orders/'.$this->order->id.'/open-contact', ['bid_id' => $bid->id], $headers)
        ->assertOk()
        ->assertHeader('Idempotent-Replay', 'false');

    $second = $this->actingAs($this->client, 'sanctum')
        ->postJson('/api/v1/orders/'.$this->order->id.'/open-contact', ['bid_id' => $bid->id], $headers)
        ->assertOk()
        ->assertHeader('Idempotent-Replay', 'true');

    expect($second->json('data.id'))->toBe($first->json('data.id'))
        ->and($bid->refresh()->status)->toBe(BidStatus::ContactsExchanged)
        // Контакт открыт один раз — списано только 10.00.
        ->and(Wallet::query()->where('user_id', $this->master->id)->first()->balance_tjs)->toBe('90.00')
        ->and(IdempotencyRecord::query()->count())->toBe(1);
});

it('rejects the same key with a different payload on the same operation', function () {
    $headers = ['Idempotency-Key' => 'contact-key-0004'];

    $bid = OrderBid::factory()->create([
        'order_id' => $this->order->id,
        'specialist_id' => $this->master->id,
        'status' => BidStatus::Sent,
    ]);
    $otherBid = OrderBid::factory()->create([
        'order_id' => $this->order->id,
        'specialist_id' => CreatesMasters::make()->user->id,
        'status' => BidStatus::Sent,
    ]);

    $this->actingAs($this->client, 'sanctum')
        ->postJson('/api/v1/orders/'.$this->order->id.'/open-contact', ['bid_id' => $bid->id], $headers)
        ->assertOk();

    $this->actingAs($this->client, 'sanctum')
        ->postJson('/api/v1/orders/'.$this->order->id.'/open-contact', ['bid_id' => $otherBid->id], $headers)
        ->assertStatus(422)
        ->assertJsonValidationErrors(['Idempotency-Key']);

    expect($bid->refresh()->status)->toBe(BidStatus::ContactsExchanged)
        ->and($otherBid->refresh()->status)->toBe(BidStatus::Sent)
        ->and(Wallet::query()->where('user_id', $this->master->id)->first()->balance_tjs)->toBe('90.00');
});

it('records the operation in its own column when the column exists', function () {
    // Колонку operation добавляет миграция 2026_12_04_000003; код обязан
    // работать и без неё, и с ней. Если миграция уже применилась — не дублируем.
    if (! Schema::hasColumn('idempotency_records', 'operation')) {
        Schema::table('idempotency_records', function (Blueprint $table): void {
            $table->string('operation', 64)->nullable();
        });
    }

    $headers = ['Idempotency-Key' => 'shared-key-0005'];

    $this->actingAs($this->master, 'sanctum')
        ->postJson('/api/v1/orders/'.$this->order->id.'/bids', ['message' => 'Приеду сегодня'], $headers)
        ->assertCreated()
        ->assertHeader('Idempotent-Replay', 'false');

    $bid = OrderBid::query()->sole();

    $this->actingAs($this->client, 'sanctum')
        ->postJson('/api/v1/orders/'.$this->order->id.'/open-contact', ['bid_id' => $bid->id], $headers)
        ->assertOk()
        ->assertHeader('Idempotent-Replay', 'false');

    expect(IdempotencyRecord::query()->orderBy('operation')->pluck('operation')->all())
        ->toBe(['orders.bid', 'orders.open_contact']);

    // Повтор той же операции с тем же ключом — replay.
    $this->actingAs($this->client, 'sanctum')
        ->postJson('/api/v1/orders/'.$this->order->id.'/open-contact', ['bid_id' => $bid->id], $headers)
        ->assertOk()
        ->assertHeader('Idempotent-Replay', 'true');

    expect(IdempotencyRecord::query()->count())->toBe(2);
});
