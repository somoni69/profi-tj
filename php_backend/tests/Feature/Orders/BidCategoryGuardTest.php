<?php

declare(strict_types=1);

use App\Modules\Auth\Models\User;
use App\Modules\Billing\Contracts\WalletServiceInterface;
use App\Modules\Catalog\Models\Category;
use App\Modules\Catalog\Models\City;
use App\Modules\Chat\Contracts\ChatServiceInterface;
use App\Modules\Orders\Models\Order;
use App\Modules\Orders\Models\OrderBid;
use App\Modules\Specialist\Models\SpecialistService;
use Illuminate\Support\Facades\Queue;
use Tests\Feature\Orders\Support\FakeChatService;
use Tests\Feature\Orders\Support\FakeWalletService;
use Tests\Feature\Specialist\Support\CreatesMasters;

/*
| B-L6: «невидимый» платный отклик. GET /orders/{id} прятал от мастера заказ
| вне его категорий, но отклик на такой заказ проходил и списывал деньги.
| Теперь категория проверяется ДО списания: 422, деньги не тронуты.
*/

beforeEach(function () {
    $this->wallet = new FakeWalletService;
    $this->chat = new FakeChatService;
    $this->app->instance(WalletServiceInterface::class, $this->wallet);
    $this->app->instance(ChatServiceInterface::class, $this->chat);

    Queue::fake();

    $this->client = User::factory()->create();
    $this->master = CreatesMasters::make()->user;
});

it('rejects a bid on an order outside the master categories without charging', function () {
    $masterCategory = Category::factory()->create();
    $orderCategory = Category::factory()->create();

    SpecialistService::factory()->create([
        'user_id' => $this->master->id,
        'category_id' => $masterCategory->id,
    ]);

    $order = Order::factory()->create([
        'client_id' => $this->client->id,
        'category_id' => $orderCategory->id,
        'city_id' => City::factory()->create()->id,
    ]);

    // Премиум: такой заказ мастеру не виден (нет услуги в этой категории).
    $this->actingAs($this->master, 'sanctum')
        ->getJson('/api/v1/orders/'.$order->id)
        ->assertNotFound();

    $this->actingAs($this->master, 'sanctum')
        ->postJson('/api/v1/orders/'.$order->id.'/bids', ['message' => 'Готов помочь'])
        ->assertStatus(422)
        ->assertJsonValidationErrors(['order']);

    // Деньги не списаны, отклик не создан, чат не открыт.
    expect($this->wallet->callsOf('chargeForBid'))->toBe([])
        ->and($this->wallet->callsOf('chargeForContactOpen'))->toBe([])
        ->and(OrderBid::query()->count())->toBe(0)
        ->and($this->chat->openedFor)->toBe([])
        ->and($order->refresh()->bids_count)->toBe(0);
});

it('rejects a bid when the master has no services at all', function () {
    $order = Order::factory()->create([
        'client_id' => $this->client->id,
        'city_id' => City::factory()->create()->id,
    ]);

    $this->actingAs($this->master, 'sanctum')
        ->postJson('/api/v1/orders/'.$order->id.'/bids', ['message' => 'Готов помочь'])
        ->assertStatus(422)
        ->assertJsonValidationErrors(['order']);

    expect($this->wallet->callsOf('chargeForBid'))->toBe([])
        ->and(OrderBid::query()->count())->toBe(0);
});

it('allows a bid when the order category matches the master service', function () {
    $category = Category::factory()->create(['lead_price_tjs' => '5.00']);

    SpecialistService::factory()->create([
        'user_id' => $this->master->id,
        'category_id' => $category->id,
    ]);

    $order = Order::factory()->create([
        'client_id' => $this->client->id,
        'category_id' => $category->id,
        'city_id' => City::factory()->create()->id,
    ]);

    $this->actingAs($this->master, 'sanctum')
        ->postJson('/api/v1/orders/'.$order->id.'/bids', ['message' => 'Готов помочь'])
        ->assertCreated();

    expect($this->wallet->callsOf('chargeForBid'))->toHaveCount(1)
        ->and(OrderBid::query()->count())->toBe(1);
});

it('allows a bid on a relative category of the master service', function () {
    // Услуга мастера — в подкатегории, заказ — в родительской: лента мастера
    // показывает оба (withRelatives), значит и отклик должен проходить.
    $parent = Category::factory()->create(['lead_price_tjs' => '5.00']);
    $child = Category::factory()->create([
        'parent_id' => $parent->id,
        'lead_price_tjs' => '5.00',
    ]);

    SpecialistService::factory()->create([
        'user_id' => $this->master->id,
        'category_id' => $child->id,
    ]);

    $order = Order::factory()->create([
        'client_id' => $this->client->id,
        'category_id' => $parent->id,
        'city_id' => City::factory()->create()->id,
    ]);

    $this->actingAs($this->master, 'sanctum')
        ->postJson('/api/v1/orders/'.$order->id.'/bids', ['message' => 'Готов помочь'])
        ->assertCreated();

    expect(OrderBid::query()->count())->toBe(1);
});

it('does not poison the idempotency key when the category check fails', function () {
    $masterCategory = Category::factory()->create(['lead_price_tjs' => '5.00']);
    $orderCategory = Category::factory()->create(['lead_price_tjs' => '5.00']);

    SpecialistService::factory()->create([
        'user_id' => $this->master->id,
        'category_id' => $masterCategory->id,
    ]);

    $wrongOrder = Order::factory()->create([
        'client_id' => $this->client->id,
        'category_id' => $orderCategory->id,
        'city_id' => City::factory()->create()->id,
    ]);

    $headers = ['Idempotency-Key' => 'bid-category-key-01'];

    $this->actingAs($this->master, 'sanctum')
        ->postJson('/api/v1/orders/'.$wrongOrder->id.'/bids', ['message' => 'Готов помочь'], $headers)
        ->assertStatus(422);

    // Ключ не записан (транзакция откатилась) — его можно использовать снова.
    $rightOrder = Order::factory()->create([
        'client_id' => $this->client->id,
        'category_id' => $masterCategory->id,
        'city_id' => City::factory()->create()->id,
    ]);

    $this->actingAs($this->master, 'sanctum')
        ->postJson('/api/v1/orders/'.$rightOrder->id.'/bids', ['message' => 'Готов помочь'], $headers)
        ->assertCreated()
        ->assertHeader('Idempotent-Replay', 'false');

    expect(OrderBid::query()->count())->toBe(1);
});
