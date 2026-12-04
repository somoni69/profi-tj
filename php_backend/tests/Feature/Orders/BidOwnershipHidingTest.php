<?php

declare(strict_types=1);

use App\Modules\Auth\Models\User;
use App\Modules\Catalog\Models\City;
use App\Modules\Orders\Models\Order;
use App\Modules\Orders\Models\OrderBid;
use Tests\Feature\Specialist\Support\CreatesMasters;

/*
| B-L1: 403 как оракул существования в модуле Orders.
| Список откликов и отметка «просмотрено» — только владельцу заказа,
| постороннему заказ не существует (404, а не 403).
*/

beforeEach(function () {
    $this->client = User::factory()->create();
    $this->master = CreatesMasters::make()->user;
    $this->order = Order::factory()->create([
        'client_id' => $this->client->id,
        'city_id' => City::factory()->create()->id,
    ]);
    $this->bid = OrderBid::factory()->create([
        'order_id' => $this->order->id,
        'specialist_id' => $this->master->id,
    ]);
});

it('hides the bid list of a foreign order as not found', function () {
    $this->actingAs($this->master, 'sanctum')
        ->getJson('/api/v1/orders/'.$this->order->id.'/bids')
        ->assertNotFound();
});

it('hides the viewed mark of a foreign order as not found', function () {
    $this->actingAs($this->master, 'sanctum')
        ->postJson('/api/v1/orders/'.$this->order->id.'/bids/viewed')
        ->assertNotFound();

    // Статус отклика не тронут.
    expect($this->bid->refresh()->status->value)->toBe('sent');
});

it('keeps the bid list available for the order owner', function () {
    $this->actingAs($this->client, 'sanctum')
        ->getJson('/api/v1/orders/'.$this->order->id.'/bids')
        ->assertOk()
        ->assertJsonCount(1, 'data');
});
