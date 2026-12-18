<?php

declare(strict_types=1);

use App\Modules\Auth\Models\User;
use App\Modules\Catalog\Models\Category;
use App\Modules\Catalog\Models\City;
use App\Modules\Catalog\Models\District;
use App\Modules\Orders\Models\Order;
use App\Modules\Specialist\Models\SpecialistService;
use App\Support\Geo\GeoMatching;
use Tests\Feature\Specialist\Support\CreatesMasters;

/*
| GET /orders/feed: лента мастера по его услугам, телефон клиента скрыт.
*/

beforeEach(function () {
    $this->city = City::factory()->create();
    $this->root = Category::factory()->create();
    $this->leaf = Category::factory()->create(['parent_id' => $this->root->id]);
    $this->otherCategory = Category::factory()->create();

    $this->master = CreatesMasters::make([], ['city_id' => $this->city->id])->user;
    SpecialistService::factory()->create(['user_id' => $this->master->id, 'category_id' => $this->leaf->id]);
});

it('shows only published orders matching master services and hides client phone', function () {
    $matching = Order::factory()->create([
        'category_id' => $this->leaf->id,
        'city_id' => $this->city->id,
        'title' => 'Подходящий заказ',
    ]);
    Order::factory()->create(['category_id' => $this->otherCategory->id]); // чужая категория
    Order::factory()->create(['category_id' => $this->leaf->id, 'status' => 'cancelled']); // не published
    Order::factory()->create(['category_id' => $this->leaf->id, 'client_id' => $this->master->id]); // свой заказ

    $response = $this->actingAs($this->master, 'sanctum')->getJson('/api/v1/orders/feed');

    $response->assertOk()
        ->assertJsonCount(1, 'data')
        ->assertJsonPath('data.0.id', $matching->id)
        ->assertJsonPath('data.0.title', 'Подходящий заказ')
        ->assertJsonPath('data.0.client.name', $matching->client->name)
        ->assertJsonPath('meta.per_page', 20);

    expect($response->json('data.0.client'))->not->toHaveKey('phone');
    expect($response->json('data.0'))->toHaveKeys([
        'id', 'title', 'description', 'budget_tjs', 'category', 'city',
        'address_text', 'desired_date', 'urgency', 'bids_count', 'created_at', 'client',
    ]);
});

it('matches orders in parent category when master serves the root', function () {
    $rootMaster = CreatesMasters::make()->user;
    SpecialistService::factory()->create(['user_id' => $rootMaster->id, 'category_id' => $this->root->id]);

    $leafOrder = Order::factory()->create(['category_id' => $this->leaf->id]);

    $this->actingAs($rootMaster, 'sanctum')
        ->getJson('/api/v1/orders/feed')
        ->assertOk()
        ->assertJsonCount(1, 'data')
        ->assertJsonPath('data.0.id', $leafOrder->id);
});

it('matches root orders when master serves a leaf', function () {
    $rootOrder = Order::factory()->create(['category_id' => $this->root->id]);

    $this->actingAs($this->master, 'sanctum')
        ->getJson('/api/v1/orders/feed')
        ->assertOk()
        ->assertJsonCount(1, 'data')
        ->assertJsonPath('data.0.id', $rootOrder->id);
});

it('filters feed by category, city and district', function () {
    $district = District::factory()->create(['city_id' => $this->city->id]);
    $otherCity = City::factory()->create();

    $inDistrict = Order::factory()->create([
        'category_id' => $this->leaf->id, 'city_id' => $this->city->id, 'district_id' => $district->id,
    ]);
    Order::factory()->create(['category_id' => $this->leaf->id, 'city_id' => $this->city->id]);
    Order::factory()->create(['category_id' => $this->leaf->id, 'city_id' => $otherCity->id]);

    $this->actingAs($this->master, 'sanctum')
        ->getJson('/api/v1/orders/feed?district_id='.$district->id)
        ->assertOk()
        ->assertJsonCount(1, 'data')
        ->assertJsonPath('data.0.id', $inDistrict->id);

    $this->actingAs($this->master, 'sanctum')
        ->getJson('/api/v1/orders/feed?city_id='.$otherCity->id)
        ->assertOk()
        ->assertJsonCount(1, 'data');

    $this->actingAs($this->master, 'sanctum')
        ->getJson('/api/v1/orders/feed?category_id='.$this->otherCategory->id)
        ->assertOk()
        ->assertJsonCount(0, 'data');
});

it('filters feed by geo radius (haversine fallback on sqlite, PostGIS on pgsql)', function () {
    $near = Order::factory()->create([
        'category_id' => $this->leaf->id,
        'location_latitude' => 38.5600, 'location_longitude' => 68.7900,
    ]);
    $far = Order::factory()->create([
        'category_id' => $this->leaf->id,
        'location_latitude' => 40.2826, 'location_longitude' => 69.6222, // Худжанд, ~205 км
    ]);
    Order::factory()->create(['category_id' => $this->leaf->id]); // без координат

    // На pgsql фильтр идёт по GEOGRAPHY-колонке orders.location, а её
    // заполняет сервис публикации заказа (фабрика этого не делает).
    // Синхронизируем точку явно, иначе на PostgreSQL проверялась бы пустая
    // выборка вместо радиуса. На sqlite вызов — no-op (guard по драйверу).
    foreach ([$near, $far] as $order) {
        app(GeoMatching::class)->syncGeographyPoint(
            $order,
            'location',
            (float) $order->location_latitude,
            (float) $order->location_longitude,
        );
    }

    $this->actingAs($this->master, 'sanctum')
        ->getJson('/api/v1/orders/feed?lat=38.5598&lng=68.7870&radius_km=15')
        ->assertOk()
        ->assertJsonCount(1, 'data')
        ->assertJsonPath('data.0.id', $near->id);
});

it('denies feed to guests and non-specialists', function () {
    $this->getJson('/api/v1/orders/feed')->assertStatus(401);

    $client = User::factory()->create();
    $this->actingAs($client, 'sanctum')->getJson('/api/v1/orders/feed')->assertStatus(403);
});

it('returns empty feed for master without services', function () {
    $noServices = CreatesMasters::make()->user;
    Order::factory()->create(['category_id' => $this->leaf->id]);

    $this->actingAs($noServices, 'sanctum')
        ->getJson('/api/v1/orders/feed')
        ->assertOk()
        ->assertJsonCount(0, 'data');
});
