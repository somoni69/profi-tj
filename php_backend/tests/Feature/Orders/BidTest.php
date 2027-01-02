<?php

declare(strict_types=1);

use App\Enums\BidStatus;
use App\Modules\Auth\Models\User;
use App\Modules\Billing\Contracts\ResponseLedgerInterface;
use App\Modules\Catalog\Models\Category;
use App\Modules\Catalog\Models\City;
use App\Modules\Chat\Contracts\ChatServiceInterface;
use App\Modules\Orders\Jobs\SendPushJob;
use App\Modules\Orders\Models\Order;
use App\Modules\Orders\Models\OrderBid;
use App\Modules\Specialist\Models\SpecialistService;
use Illuminate\Support\Facades\Queue;
use Tests\Feature\Orders\Support\FakeChatService;
use Tests\Feature\Orders\Support\FakeResponseLedger;
use Tests\Feature\Specialist\Support\CreatesMasters;

/*
| POST /orders/{id}/bids: бесплатный отклик, чат (фейк),
| push клиенту, 422 при повторе.
*/

beforeEach(function () {
    $this->ledger = new FakeResponseLedger;
    $this->chat = new FakeChatService;
    $this->app->instance(ResponseLedgerInterface::class, $this->ledger);
    $this->app->instance(ChatServiceInterface::class, $this->chat);

    Queue::fake();

    $this->client = User::factory()->create(['name' => 'Клиент Нигина']);
    $this->category = Category::factory()->create();
    $this->order = Order::factory()->create([
        'client_id' => $this->client->id,
        'category_id' => $this->category->id,
        'city_id' => City::factory()->create()->id,
        'title' => 'Починить стиральную машину',
    ]);
    $this->master = CreatesMasters::make()->user;
    // Услуга мастера в категории заказа: иначе отклик отклоняется по категории (B-L6).
    SpecialistService::factory()->create([
        'user_id' => $this->master->id,
        'category_id' => $this->category->id,
    ]);
});

it('places a bid for free, opens chat and pushes the client', function () {
    $response = $this->actingAs($this->master, 'sanctum')
        ->postJson('/api/v1/orders/'.$this->order->id.'/bids', [
            'proposed_price_tjs' => '150.00',
            'message' => 'Приеду сегодня, опыт 10 лет.',
        ]);

    $response->assertCreated()
        ->assertJsonPath('data.proposed_price_tjs', '150.00')
        ->assertJsonPath('data.message', 'Приеду сегодня, опыт 10 лет.')
        ->assertJsonPath('data.status', 'sent')
        ->assertJsonPath('data.specialist.id', $this->master->id);

    $bid = OrderBid::query()->sole();
    expect($bid->specialist_id)->toBe($this->master->id)
        ->and($bid->status)->toBe(BidStatus::Sent);

    // Временно бесплатно: отклик не списывается.
    expect($this->ledger->spent)->toBe([]);

    // bids_count увеличен.
    expect($this->order->refresh()->bids_count)->toBe(1);

    // Чат открыт по отклику.
    expect($this->chat->openedFor)->toBe([$this->master->id]);
    $this->assertDatabaseHas('chats', ['order_id' => $this->order->id, 'specialist_id' => $this->master->id]);

    // Push клиенту.
    Queue::assertPushed(SendPushJob::class, function (SendPushJob $job): bool {
        return $job->user->id === $this->client->id
            && str_contains($job->body, 'Починить стиральную машину')
            && $job->data['type'] === 'bid_received';
    });
});

it('places a bid for free even when the ledger is empty', function () {
    $this->ledger->empty = true;

    $this->actingAs($this->master, 'sanctum')
        ->postJson('/api/v1/orders/'.$this->order->id.'/bids', ['message' => 'Готов помочь'])
        ->assertCreated();

    expect(OrderBid::query()->count())->toBe(1)
        ->and($this->order->refresh()->bids_count)->toBe(1)
        ->and($this->chat->openedFor)->toBe([$this->master->id])
        ->and($this->ledger->spent)->toBe([]);

    Queue::assertPushed(SendPushJob::class);
});

it('rejects duplicate bid with 422', function () {
    OrderBid::factory()->create(['order_id' => $this->order->id, 'specialist_id' => $this->master->id]);

    $this->actingAs($this->master, 'sanctum')
        ->postJson('/api/v1/orders/'.$this->order->id.'/bids', ['message' => 'Ещё раз'])
        ->assertStatus(422)
        ->assertJsonValidationErrors(['bid']);

    expect($this->ledger->spent)->toBe([]);
});

it('rejects bid on own order with 422', function () {
    $ownOrder = Order::factory()->create(['client_id' => $this->master->id]);

    $this->actingAs($this->master, 'sanctum')
        ->postJson('/api/v1/orders/'.$ownOrder->id.'/bids', ['message' => 'Свой заказ'])
        ->assertStatus(422)
        ->assertJsonValidationErrors(['order']);
});

it('rejects bid on non-published order with 422', function () {
    $this->order->forceFill(['status' => 'cancelled'])->save();

    $this->actingAs($this->master, 'sanctum')
        ->postJson('/api/v1/orders/'.$this->order->id.'/bids', ['message' => 'Поздно'])
        ->assertStatus(422)
        ->assertJsonValidationErrors(['order']);
});

it('denies bids to non-activated users and guests', function () {
    $this->postJson('/api/v1/orders/'.$this->order->id.'/bids', ['message' => 'Гость'])
        ->assertStatus(401);

    $client = User::factory()->create();

    $this->actingAs($client, 'sanctum')
        ->postJson('/api/v1/orders/'.$this->order->id.'/bids', ['message' => 'Я не мастер'])
        ->assertStatus(403);
});

it('validates bid message', function () {
    $this->actingAs($this->master, 'sanctum')
        ->postJson('/api/v1/orders/'.$this->order->id.'/bids', [])
        ->assertStatus(422)
        ->assertJsonValidationErrors(['message']);
});

it('lists bids with specialist cards for the owner and does not change their status', function () {
    $bid = OrderBid::factory()->create([
        'order_id' => $this->order->id,
        'specialist_id' => $this->master->id,
        'status' => BidStatus::Sent,
    ]);

    $response = $this->actingAs($this->client, 'sanctum')
        ->getJson('/api/v1/orders/'.$this->order->id.'/bids');

    $response->assertOk()
        ->assertJsonCount(1, 'data')
        ->assertJsonPath('data.0.id', $bid->id)
        ->assertJsonPath('data.0.specialist.id', $this->master->id)
        ->assertJsonPath('data.0.specialist.name', $this->master->name)
        ->assertJsonPath('meta.per_page', 20)
        ->assertJsonPath('meta.total', 1);

    // GET ничего не меняет: отметка «просмотрено» — отдельный POST.
    expect($bid->refresh()->status)->toBe(BidStatus::Sent);
});

it('exposes the specialist phone to the owner after contacts exchanged', function () {
    OrderBid::factory()->create([
        'order_id' => $this->order->id,
        'specialist_id' => $this->master->id,
        'status' => BidStatus::ContactsExchanged,
    ]);

    $this->actingAs($this->client, 'sanctum')
        ->getJson('/api/v1/orders/'.$this->order->id.'/bids')
        ->assertOk()
        ->assertJsonPath('data.0.specialist_phone', $this->master->phone);
});

it('paginates the owner bid list', function () {
    OrderBid::factory()->count(25)->create(['order_id' => $this->order->id]);

    $response = $this->actingAs($this->client, 'sanctum')
        ->getJson('/api/v1/orders/'.$this->order->id.'/bids');

    $response->assertOk()
        ->assertJsonCount(20, 'data')
        ->assertJsonPath('meta.per_page', 20)
        ->assertJsonPath('meta.total', 25)
        ->assertJsonPath('meta.last_page', 2);
});

it('marks bids as viewed through the explicit endpoint', function () {
    $sent = OrderBid::factory()->create([
        'order_id' => $this->order->id,
        'specialist_id' => $this->master->id,
        'status' => BidStatus::Sent,
    ]);
    $alreadyViewed = OrderBid::factory()->create([
        'order_id' => $this->order->id,
        'status' => BidStatus::ViewedByClient,
    ]);

    $this->actingAs($this->client, 'sanctum')
        ->postJson('/api/v1/orders/'.$this->order->id.'/bids/viewed')
        ->assertOk()
        ->assertJsonPath('data.viewed', 1);

    expect($sent->refresh()->status)->toBe(BidStatus::ViewedByClient)
        ->and($alreadyViewed->refresh()->status)->toBe(BidStatus::ViewedByClient);

    // Идемпотентно: повторный вызов ничего не меняет.
    $this->actingAs($this->client, 'sanctum')
        ->postJson('/api/v1/orders/'.$this->order->id.'/bids/viewed')
        ->assertOk()
        ->assertJsonPath('data.viewed', 0);
});

it('hides the bid list of a foreign order from non-owners when marking as viewed', function () {
    $bid = OrderBid::factory()->create([
        'order_id' => $this->order->id,
        'specialist_id' => $this->master->id,
        'status' => BidStatus::Sent,
    ]);

    // Чужой заказ — 404, а не 403 (B-L1).
    $this->actingAs($this->master, 'sanctum')
        ->postJson('/api/v1/orders/'.$this->order->id.'/bids/viewed')
        ->assertNotFound();

    expect($bid->refresh()->status)->toBe(BidStatus::Sent);
});

it('hides the bid list of a foreign order from non-owners', function () {
    // Чужой заказ — 404, а не 403: 403 подтверждал бы существование (B-L1).
    $this->actingAs($this->master, 'sanctum')
        ->getJson('/api/v1/orders/'.$this->order->id.'/bids')
        ->assertNotFound();
});

it('lists my bids with order cards', function () {
    OrderBid::factory()->create(['order_id' => $this->order->id, 'specialist_id' => $this->master->id]);
    OrderBid::factory()->create(); // чужой отклик

    $response = $this->actingAs($this->master, 'sanctum')
        ->getJson('/api/v1/bids/my');

    $response->assertOk()
        ->assertJsonCount(1, 'data')
        ->assertJsonPath('data.0.order.id', $this->order->id)
        ->assertJsonPath('data.0.order.title', 'Починить стиральную машину')
        ->assertJsonPath('meta.per_page', 20);

    expect($response->json('data.0.order.client'))->not->toHaveKey('phone');
});

it('denies bids until the profile is approved', function () {
    $this->master->specialistProfile->forceFill(['approved_at' => null])->save();

    $this->actingAs($this->master, 'sanctum')
        ->postJson('/api/v1/orders/'.$this->order->id.'/bids', ['message' => 'Готов помочь'])
        ->assertForbidden();

    expect($this->ledger->spent)->toBe([])
        ->and(OrderBid::query()->count())->toBe(0);
});

it('limits placing bids to the configured rate limit', function () {
    $limit = (int) config('profi.rate_limits.order_bids_per_minute', 10);
    $orders = Order::factory()->count($limit + 1)->create([
        'client_id' => $this->client->id,
        'category_id' => $this->category->id,
        'city_id' => $this->order->city_id,
    ]);

    for ($i = 0; $i < $limit; $i++) {
        $this->actingAs($this->master, 'sanctum')
            ->postJson('/api/v1/orders/'.$orders->get($i)->id.'/bids', ['message' => "Отклик {$i}"])
            ->assertCreated();
    }

    $this->actingAs($this->master, 'sanctum')
        ->postJson('/api/v1/orders/'.$orders->get($limit)->id.'/bids', ['message' => 'Лишний отклик'])
        ->assertStatus(429);

    expect(OrderBid::query()->count())->toBe($limit);
});
