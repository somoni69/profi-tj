<?php

declare(strict_types=1);

use App\Enums\BidStatus;
use App\Enums\OrderStatus;
use App\Modules\Auth\Models\User;
use App\Modules\Catalog\Models\Category;
use App\Modules\Orders\Models\Order;
use App\Modules\Orders\Models\OrderBid;
use App\Modules\Specialist\Models\SpecialistService;
use Illuminate\Support\Facades\DB;
use Tests\Feature\Specialist\Support\CreatesMasters;

/*
| Аддитивные поля для приложения мастера: my_bid_status в ленте и в заказе,
| status заказа в «Моих откликах». Чужие отклики не раскрываются.
*/

beforeEach(function (): void {
    $this->client = User::factory()->create();
    $this->category = Category::factory()->create();

    $this->makeMaster = function (): User {
        $master = CreatesMasters::make()->user;
        SpecialistService::factory()->create(['user_id' => $master->id, 'category_id' => $this->category->id]);

        return $master;
    };

    $this->master = ($this->makeMaster)();
    $this->other = ($this->makeMaster)();

    $this->makeOrder = fn (): Order => Order::factory()->create([
        'client_id' => $this->client->id,
        'category_id' => $this->category->id,
    ]);
});

it('shows the own bid status on feed cards with a single query', function (): void {
    $mine = ($this->makeOrder)();
    $foreign = ($this->makeOrder)();
    $empty = ($this->makeOrder)();

    OrderBid::factory()->create([
        'order_id' => $mine->id, 'specialist_id' => $this->master->id, 'status' => BidStatus::ViewedByClient,
    ]);
    OrderBid::factory()->create([
        'order_id' => $foreign->id, 'specialist_id' => $this->other->id, 'status' => BidStatus::ContactsExchanged,
    ]);

    $bidQueries = 0;
    DB::listen(function ($query) use (&$bidQueries): void {
        if (str_contains($query->sql, 'from "order_bids"')) {
            $bidQueries++;
        }
    });

    $cards = $this->actingAs($this->master, 'sanctum')
        ->getJson('/api/v1/orders/feed')
        ->assertOk()
        ->assertJsonCount(3, 'data')
        ->json('data');

    $statuses = array_column($cards, 'my_bid_status', 'id');

    expect($statuses)->toHaveCount(3)
        ->and($statuses[$mine->id])->toBe('viewed_by_client')
        ->and($statuses[$foreign->id])->toBeNull()
        ->and($statuses[$empty->id])->toBeNull()
        ->and($bidQueries)->toBe(1);
});

it('shows the own bid status in the order and hides it from the owner', function (): void {
    $order = ($this->makeOrder)();
    OrderBid::factory()->create([
        'order_id' => $order->id, 'specialist_id' => $this->master->id, 'status' => BidStatus::Sent,
    ]);
    $url = '/api/v1/orders/'.$order->id;

    $this->actingAs($this->master, 'sanctum')
        ->getJson($url)
        ->assertOk()
        ->assertJsonPath('data.my_bid_status', 'sent');

    // Не откликался — поле есть, но null; чужой отклик не виден.
    $data = $this->actingAs($this->other, 'sanctum')->getJson($url)->assertOk()->json('data');

    expect($data)->toHaveKey('my_bid_status')
        ->and($data['my_bid_status'])->toBeNull()
        ->and($data)->not->toHaveKey('bids');

    $this->actingAs($this->client, 'sanctum')
        ->getJson($url)
        ->assertOk()
        ->assertJsonMissingPath('data.my_bid_status');
});

it('returns the order status inside my bids', function (): void {
    $order = ($this->makeOrder)();
    $order->forceFill(['status' => OrderStatus::InProgress])->save();
    OrderBid::factory()->create([
        'order_id' => $order->id, 'specialist_id' => $this->master->id, 'status' => BidStatus::Rejected,
    ]);

    $this->actingAs($this->master, 'sanctum')
        ->getJson('/api/v1/bids/my')
        ->assertOk()
        ->assertJsonPath('data.0.status', 'rejected')
        ->assertJsonPath('data.0.order.id', $order->id)
        ->assertJsonPath('data.0.order.status', 'in_progress')
        ->assertJsonMissingPath('data.0.order.client.phone')
        ->assertJsonMissingPath('data.0.order.my_bid_status');
});
