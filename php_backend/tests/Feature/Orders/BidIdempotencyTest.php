<?php

declare(strict_types=1);

use App\Enums\BidStatus;
use App\Modules\Auth\Models\User;
use App\Modules\Billing\Contracts\WalletServiceInterface;
use App\Modules\Billing\Models\Wallet;
use App\Modules\Catalog\Models\Category;
use App\Modules\Catalog\Models\City;
use App\Modules\Orders\Jobs\SendPushJob;
use App\Modules\Orders\Models\Order;
use App\Modules\Orders\Models\OrderBid;
use App\Modules\Specialist\Models\SpecialistService;
use Illuminate\Support\Facades\Queue;
use Illuminate\Support\Str;
use Tests\Feature\Specialist\Support\CreatesMasters;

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
    // Услуга мастера в категории заказа — иначе отклик не проходит по категории (B-L6).
    SpecialistService::factory()->create([
        'user_id' => $this->master->id,
        'category_id' => $this->category->id,
    ]);
    app(WalletServiceInterface::class)->creditTopup($this->master, '100.00', (string) Str::uuid7(), 'test');
});

it('replays a bid with the same Idempotency-Key and does not charge twice', function () {
    $headers = ['Idempotency-Key' => 'bid-key-0001'];
    $payload = ['message' => 'Приеду сегодня', 'proposed_price_tjs' => '150'];

    $first = $this->actingAs($this->master, 'sanctum')
        ->postJson('/api/v1/orders/'.$this->order->id.'/bids', $payload, $headers)
        ->assertCreated()
        ->assertHeader('Idempotent-Replay', 'false');

    $second = $this->actingAs($this->master, 'sanctum')
        ->postJson('/api/v1/orders/'.$this->order->id.'/bids', [
            'message' => 'Приеду сегодня',
            'proposed_price_tjs' => '150.00',
        ], $headers)
        ->assertCreated()
        ->assertHeader('Idempotent-Replay', 'true');

    expect($second->json('data.id'))->toBe($first->json('data.id'))
        ->and(OrderBid::query()->count())->toBe(1)
        ->and(Wallet::query()->where('user_id', $this->master->id)->first()->balance_tjs)->toBe('95.00');

    Queue::assertPushed(SendPushJob::class, 1);
});

it('rejects the same Idempotency-Key when the bid payload changes', function () {
    $headers = ['Idempotency-Key' => 'bid-key-0002'];

    $this->actingAs($this->master, 'sanctum')
        ->postJson('/api/v1/orders/'.$this->order->id.'/bids', ['message' => 'Первый текст'], $headers)
        ->assertCreated();

    $this->actingAs($this->master, 'sanctum')
        ->postJson('/api/v1/orders/'.$this->order->id.'/bids', ['message' => 'Другой текст'], $headers)
        ->assertStatus(422)
        ->assertJsonValidationErrors(['Idempotency-Key']);

    expect(OrderBid::query()->count())->toBe(1)
        ->and(OrderBid::query()->sole()->status)->toBe(BidStatus::Sent)
        ->and(Wallet::query()->where('user_id', $this->master->id)->first()->balance_tjs)->toBe('95.00');
});

it('rejects a malformed Idempotency-Key on a bid', function () {
    $this->actingAs($this->master, 'sanctum')
        ->postJson('/api/v1/orders/'.$this->order->id.'/bids', ['message' => 'Короткий ключ'], [
            'Idempotency-Key' => 'short',
        ])
        ->assertStatus(422)
        ->assertJsonValidationErrors(['idempotency_key']);

    expect(OrderBid::query()->count())->toBe(0)
        ->and(Wallet::query()->where('user_id', $this->master->id)->first()->balance_tjs)->toBe('100.00');
});

it('replays contact open and rejects the same key for another bid', function () {
    $other = CreatesMasters::make()->user;
    SpecialistService::factory()->create([
        'user_id' => $other->id,
        'category_id' => $this->category->id,
    ]);
    app(WalletServiceInterface::class)->creditTopup($other, '100.00', (string) Str::uuid7(), 'test');

    $firstBid = $this->actingAs($this->master, 'sanctum')
        ->postJson('/api/v1/orders/'.$this->order->id.'/bids', ['message' => 'Я первый'])
        ->assertCreated()
        ->json('data.id');

    $secondBid = $this->actingAs($other, 'sanctum')
        ->postJson('/api/v1/orders/'.$this->order->id.'/bids', ['message' => 'Я второй'])
        ->assertCreated()
        ->json('data.id');

    $headers = ['Idempotency-Key' => 'contact-key-01'];

    $opened = $this->actingAs($this->client, 'sanctum')
        ->postJson('/api/v1/orders/'.$this->order->id.'/open-contact', ['bid_id' => $firstBid], $headers)
        ->assertOk()
        ->assertHeader('Idempotent-Replay', 'false');

    $replay = $this->actingAs($this->client, 'sanctum')
        ->postJson('/api/v1/orders/'.$this->order->id.'/open-contact', ['bid_id' => $firstBid], $headers)
        ->assertOk()
        ->assertHeader('Idempotent-Replay', 'true');

    expect($replay->json('data.id'))->toBe($opened->json('data.id'))
        ->and($replay->json('data.status'))->toBe('contacts_exchanged')
        ->and(Wallet::query()->where('user_id', $this->master->id)->first()->balance_tjs)->toBe('85.00');

    $this->actingAs($this->client, 'sanctum')
        ->postJson('/api/v1/orders/'.$this->order->id.'/open-contact', ['bid_id' => $secondBid], $headers)
        ->assertStatus(422)
        ->assertJsonValidationErrors(['Idempotency-Key']);

    expect(OrderBid::query()->find($secondBid)->status)->toBe(BidStatus::Sent)
        ->and(Wallet::query()->where('user_id', $other->id)->first()->balance_tjs)->toBe('95.00');
});
