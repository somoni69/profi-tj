<?php

declare(strict_types=1);

use App\Enums\BidStatus;
use App\Enums\OrderStatus;
use App\Modules\Auth\Models\User;
use App\Modules\Catalog\Models\Category;
use App\Modules\Catalog\Models\City;
use App\Modules\Orders\Models\Order;
use App\Modules\Orders\Models\OrderAttachment;
use App\Modules\Orders\Models\OrderBid;
use App\Modules\Specialist\Models\SpecialistService;
use Illuminate\Support\Facades\Storage;
use Tests\Feature\Specialist\Support\CreatesMasters;

/*
| GET /orders/{id}: владелец видит bids/attachments/location/телефон;
| мастер — без контактов до обмена; чужой клиент — 403.
*/

beforeEach(function () {
    Storage::fake('public_media');

    $this->client = User::factory()->create(['name' => 'Клиент Фаррух', 'phone' => '+992901112233']);
    $this->order = Order::factory()->create([
        'client_id' => $this->client->id,
        'category_id' => Category::factory()->create()->id,
        'city_id' => City::factory()->create()->id,
        'location_latitude' => 38.5598,
        'location_longitude' => 68.7870,
    ]);
    OrderAttachment::factory()->create(['order_id' => $this->order->id, 's3_key' => 'orders/photo.jpg']);

    $this->master = CreatesMasters::make()->user;
});

it('shows owner the full order with bids, attachments and location', function () {
    $bid = OrderBid::factory()->create([
        'order_id' => $this->order->id,
        'specialist_id' => $this->master->id,
        'proposed_price_tjs' => '250.00',
        'message' => 'Сделаю за день',
    ]);

    $response = $this->actingAs($this->client, 'sanctum')
        ->getJson('/api/v1/orders/'.$this->order->id);

    $response->assertOk()
        ->assertJsonPath('data.id', $this->order->id)
        ->assertJsonPath('data.status', 'published')
        ->assertJsonPath('data.client_id', $this->client->id)
        ->assertJsonPath('data.client.name', 'Клиент Фаррух')
        ->assertJsonPath('data.client.phone', '+992901112233')
        ->assertJsonPath('data.location.latitude', 38.5598)
        ->assertJsonCount(1, 'data.attachments')
        ->assertJsonPath('data.attachments.0.url', Storage::disk('public_media')->url('orders/photo.jpg'))
        ->assertJsonCount(1, 'data.bids')
        ->assertJsonPath('data.bids.0.id', $bid->id)
        ->assertJsonPath('data.bids.0.specialist.id', $this->master->id)
        ->assertJsonPath('data.bids.0.proposed_price_tjs', '250.00')
        ->assertJsonPath('data.bids.0.message', 'Сделаю за день')
        ->assertJsonPath('data.bids.0.status', 'sent');

    expect($response->json('data.bids.0'))->not->toHaveKey('specialist_phone');
});

it('reveals specialist phone to owner after contacts exchanged or accepted', function () {
    foreach ([BidStatus::ContactsExchanged, BidStatus::Accepted] as $status) {
        $bid = OrderBid::factory()->create([
            'order_id' => $this->order->id,
            'specialist_id' => $this->master->id,
            'status' => $status,
        ]);

        $this->actingAs($this->client, 'sanctum')
            ->getJson('/api/v1/orders/'.$this->order->id)
            ->assertOk()
            ->assertJsonPath('data.bids.0.specialist_phone', $this->master->phone);

        $bid->delete();
    }
});

it('hides client contacts from specialist until contacts exchanged', function () {
    OrderBid::factory()->create([
        'order_id' => $this->order->id,
        'specialist_id' => $this->master->id,
        'status' => BidStatus::Sent,
    ]);

    $response = $this->actingAs($this->master, 'sanctum')
        ->getJson('/api/v1/orders/'.$this->order->id);

    $response->assertOk()
        ->assertJsonPath('data.client.name', 'Клиент Фаррух');

    expect($response->json('data.client'))->not->toHaveKey('phone');
    expect($response->json('data'))->not->toHaveKey('bids')
        ->and($response->json('data'))->not->toHaveKey('location');
});

it('hides client_id and order photos from a specialist before contacts exchange', function () {
    OrderBid::factory()->create([
        'order_id' => $this->order->id,
        'specialist_id' => $this->master->id,
        'status' => BidStatus::Sent,
    ]);

    $response = $this->actingAs($this->master, 'sanctum')
        ->getJson('/api/v1/orders/'.$this->order->id)
        ->assertOk();

    // UUID клиента связывает его заказы между мастерами, фото проблемы
    // видны только после оплаты открытия контакта.
    expect($response->json('data'))->not->toHaveKey('client_id')
        ->and($response->json('data'))->not->toHaveKey('attachments');
});

it('reveals client_id and order photos to a specialist after contacts exchanged', function () {
    OrderBid::factory()->create([
        'order_id' => $this->order->id,
        'specialist_id' => $this->master->id,
        'status' => BidStatus::ContactsExchanged,
    ]);

    $response = $this->actingAs($this->master, 'sanctum')
        ->getJson('/api/v1/orders/'.$this->order->id)
        ->assertOk();

    $response->assertJsonPath('data.client_id', $this->client->id)
        ->assertJsonCount(1, 'data.attachments')
        ->assertJsonPath('data.attachments.0.url', Storage::disk('public_media')->url('orders/photo.jpg'));
});

it('reveals client phone to specialist after contacts_exchanged', function () {
    OrderBid::factory()->create([
        'order_id' => $this->order->id,
        'specialist_id' => $this->master->id,
        'status' => BidStatus::ContactsExchanged,
    ]);

    $this->actingAs($this->master, 'sanctum')
        ->getJson('/api/v1/orders/'.$this->order->id)
        ->assertOk()
        ->assertJsonPath('data.client.phone', '+992901112233')
        ->assertJsonPath('data.location.latitude', 38.5598);
});

it('reveals client phone to accepted specialist', function () {
    OrderBid::factory()->create([
        'order_id' => $this->order->id,
        'specialist_id' => $this->master->id,
        'status' => BidStatus::Accepted,
    ]);

    $this->actingAs($this->master, 'sanctum')
        ->getJson('/api/v1/orders/'.$this->order->id)
        ->assertOk()
        ->assertJsonPath('data.client.phone', '+992901112233');
});

it('allows a matching specialist to view a published order without contacts', function () {
    SpecialistService::factory()->create([
        'user_id' => $this->master->id,
        'category_id' => $this->order->category_id,
    ]);

    $response = $this->actingAs($this->master, 'sanctum')
        ->getJson('/api/v1/orders/'.$this->order->id);

    $response->assertOk();
    expect($response->json('data.client'))->not->toHaveKey('phone')
        ->and($response->json('data'))->not->toHaveKey('location');
});

it('hides orders from a specialist who does not match and has no bid', function () {
    $this->actingAs($this->master, 'sanctum')
        ->getJson('/api/v1/orders/'.$this->order->id)
        ->assertNotFound();

    SpecialistService::factory()->create([
        'user_id' => $this->master->id,
        'category_id' => $this->order->category_id,
    ]);
    $this->order->forceFill(['status' => OrderStatus::Cancelled])->save();

    $this->actingAs($this->master, 'sanctum')
        ->getJson('/api/v1/orders/'.$this->order->id)
        ->assertNotFound();
});

it('forbids foreign clients and guests', function () {
    $this->getJson('/api/v1/orders/'.$this->order->id)->assertStatus(401);

    $foreign = User::factory()->create();

    $this->actingAs($foreign, 'sanctum')
        ->getJson('/api/v1/orders/'.$this->order->id)
        ->assertStatus(403);
});

it('shows fallback client name for deleted accounts', function () {
    // users.phone NOT NULL в текущей миграции ядра — анонимизация телефона в null невозможна (см. отчёт интегратору)
    $this->client->forceFill(['name' => 'Удалённый аккаунт'])->save();
    $this->client->delete(); // softDelete как в Auth AccountDeleted

    OrderBid::factory()->create([
        'order_id' => $this->order->id,
        'specialist_id' => $this->master->id,
    ]);

    $this->actingAs($this->master, 'sanctum')
        ->getJson('/api/v1/orders/'.$this->order->id)
        ->assertOk()
        ->assertJsonPath('data.client.name', 'Удалённый аккаунт');
});
