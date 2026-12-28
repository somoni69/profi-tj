<?php

declare(strict_types=1);

use App\Enums\BidStatus;
use App\Enums\OrderStatus;
use App\Modules\Auth\Models\User;
use App\Modules\Billing\Models\Wallet;
use App\Modules\Billing\Models\WalletTransaction;
use App\Modules\Catalog\Models\Category;
use App\Modules\Catalog\Models\City;
use App\Modules\Orders\Models\Order;
use App\Modules\Orders\Models\OrderBid;
use App\Modules\Specialist\Models\SpecialistService;
use Illuminate\Database\QueryException;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Queue;
use Tests\Feature\Specialist\Support\CreatesMasters;

/*
| H1: нулевая contact_open_price_tjs уводила POST /orders/{id}/open-contact
| в WalletService::debit() с суммой 0 → RuntimeException → постоянный 500.
| M4: списание идёт с кошелька МАСТЕРА, а вызывает его КЛИЕНТ — 402
| «пополните кошелёк» он исправить не может, поэтому 422 на bid_id.
|
| Деньги — на реальном WalletService (не фейке): проверяем, что ledger пуст.
*/

beforeEach(function (): void {
    Queue::fake();

    $this->client = User::factory()->create();
    $this->city = City::factory()->create();
});

it('does not open contacts for an order in a root category (no pricing)', function (): void {
    // Заказ живёт только в конечной категории: у корня нет цены открытия
    // контакта (pricingForExistingOrder() → null), поэтому контакт не открывается и деньги
    // не двигаются.
    $category = Category::factory()->create([
        'parent_id' => null,
        'lead_price_tjs' => '5.00',
        'contact_open_price_tjs' => '0.00',
    ]);

    $order = Order::factory()->create([
        'client_id' => $this->client->id,
        'category_id' => $category->id,
        'city_id' => $this->city->id,
        'status' => OrderStatus::Published,
    ]);

    $master = CreatesMasters::make()->user;
    $bid = OrderBid::factory()->create([
        'order_id' => $order->id,
        'specialist_id' => $master->id,
        'status' => BidStatus::Sent,
    ]);

    $this->actingAs($this->client, 'sanctum')
        ->postJson('/api/v1/orders/'.$order->id.'/open-contact', ['bid_id' => $bid->id])
        ->assertStatus(422)
        ->assertJsonValidationErrors(['order']);

    expect($bid->refresh()->status)->toBe(BidStatus::Sent)
        ->and(WalletTransaction::query()->count())->toBe(0)
        ->and(Wallet::query()->count())->toBe(0);
});

it('rejects a leaf category with a zero contact price at the database level', function (): void {
    if (DB::connection()->getDriverName() !== 'pgsql') {
        $this->markTestSkipped('CHECK только на PostgreSQL; тест гоняется в backend-pgsql CI job');
    }

    $root = Category::factory()->create(['parent_id' => null]);

    expect(fn () => Category::factory()->create([
        'parent_id' => $root->id,
        'contact_open_price_tjs' => '0.00',
    ]))->toThrow(QueryException::class);
});

it('still allows a root category to keep a zero contact price', function (): void {
    $root = Category::factory()->create([
        'parent_id' => null,
        'contact_open_price_tjs' => '0.00',
    ]);

    expect($root->fresh()->contact_open_price_tjs)->toBe('0.00');
});

it('returns 422 on open-contact when the master cannot pay (M4)', function (): void {
    $category = Category::factory()->create([
        'lead_price_tjs' => '5.00',
        'contact_open_price_tjs' => '10.00',
    ]);

    $order = Order::factory()->create([
        'client_id' => $this->client->id,
        'category_id' => $category->id,
        'city_id' => $this->city->id,
        'status' => OrderStatus::Published,
    ]);

    // У мастера пустой кошелёк — списать 10.00 нечем.
    $master = CreatesMasters::make()->user;
    $bid = OrderBid::factory()->create([
        'order_id' => $order->id,
        'specialist_id' => $master->id,
        'status' => BidStatus::Sent,
    ]);

    $this->actingAs($this->client, 'sanctum')
        ->postJson('/api/v1/orders/'.$order->id.'/open-contact', ['bid_id' => $bid->id])
        ->assertStatus(422)
        ->assertJsonValidationErrors(['bid_id']);

    expect($bid->refresh()->status)->toBe(BidStatus::Sent)
        ->and(WalletTransaction::query()->count())->toBe(0);
});

it('keeps 402 for the specialist paying for their own bid', function (): void {
    $category = Category::factory()->create([
        'lead_price_tjs' => '5.00',
        'contact_open_price_tjs' => '10.00',
    ]);

    $order = Order::factory()->create([
        'client_id' => $this->client->id,
        'category_id' => $category->id,
        'city_id' => $this->city->id,
        'status' => OrderStatus::Published,
    ]);

    $master = CreatesMasters::make()->user;
    SpecialistService::factory()->create([
        'user_id' => $master->id,
        'category_id' => $category->id,
    ]);

    // Мастер сам платит за свой отклик — 402 «пополните кошелёк» адресован ему.
    $this->actingAs($master, 'sanctum')
        ->postJson('/api/v1/orders/'.$order->id.'/bids', ['message' => 'Могу сегодня'])
        ->assertStatus(402);

    expect(OrderBid::query()->count())->toBe(0);
});
