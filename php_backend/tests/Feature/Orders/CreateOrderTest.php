<?php

declare(strict_types=1);

use App\Enums\OrderStatus;
use App\Modules\Auth\Models\User;
use App\Modules\Catalog\Models\Category;
use App\Modules\Catalog\Models\City;
use App\Modules\Catalog\Models\District;
use App\Modules\Orders\Events\OrderPublished;
use App\Modules\Orders\Jobs\MatchSpecialistsJob;
use App\Modules\Orders\Models\Order;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Event;
use Illuminate\Support\Facades\Queue;
use Illuminate\Support\Facades\Storage;

/*
| POST /orders: создание заказа клиентом, фото в public_media,
| событие OrderPublished → job матчинга.
*/

function orderPayload(Category $category, City $city, array $overrides = []): array
{
    return array_merge([
        'category_id' => $category->id,
        'city_id' => $city->id,
        'title' => 'Установить кондиционер Gree 12',
        'description' => 'Нужно установить кондиционер в квартире, материалы есть.',
        'budget_tjs' => '300.00',
        'address_text' => 'ул. Рудаки 100',
        'latitude' => 38.5598,
        'longitude' => 68.7870,
        'urgency' => 'today',
    ], $overrides);
}

beforeEach(function () {
    Storage::fake('public_media');
    $this->root = Category::factory()->create(['parent_id' => null]);
    $this->leaf = Category::factory()->create(['parent_id' => $this->root->id]);
    $this->city = City::factory()->create();
    $this->client = User::factory()->create();
});

it('creates a published order with attachments and dispatches OrderPublished', function () {
    Event::fake([OrderPublished::class]);

    $district = District::factory()->create(['city_id' => $this->city->id]);

    $response = $this->actingAs($this->client, 'sanctum')
        ->post('/api/v1/orders', orderPayload($this->leaf, $this->city, [
            'district_id' => $district->id,
            'desired_date' => now()->addDays(3)->toIso8601String(),
            'photos' => [
                UploadedFile::fake()->image('problem1.jpg'),
                UploadedFile::fake()->image('problem2.jpg'),
            ],
        ]), ['Accept' => 'application/json']);

    $response->assertCreated()
        ->assertJsonPath('data.status', 'published')
        ->assertJsonPath('data.title', 'Установить кондиционер Gree 12')
        ->assertJsonPath('data.budget_tjs', '300.00')
        ->assertJsonPath('data.urgency', 'today')
        ->assertJsonPath('data.category.id', $this->leaf->id)
        ->assertJsonPath('data.city.id', $this->city->id)
        ->assertJsonPath('data.district.id', $district->id)
        ->assertJsonPath('data.location.latitude', 38.5598)
        ->assertJsonPath('data.location.longitude', 68.787)
        ->assertJsonCount(2, 'data.attachments');

    $orderId = $response->json('data.id');
    expect($orderId)->toBeUuidV7();

    $order = Order::query()->findOrFail($orderId);
    expect($order->status)->toBe(OrderStatus::Published)
        ->and($order->client_id)->toBe($this->client->id)
        ->and($order->bids_count)->toBe(0);

    expect($order->attachments)->toHaveCount(2);
    foreach ($order->attachments as $attachment) {
        Storage::disk('public_media')->assertExists($attachment->s3_key);
    }

    Event::assertDispatched(OrderPublished::class, fn (OrderPublished $event): bool => $event->order->id === $orderId);
});

it('queues the matching job when OrderPublished fires', function () {
    Queue::fake();

    $this->actingAs($this->client, 'sanctum')
        ->postJson('/api/v1/orders', orderPayload($this->leaf, $this->city))
        ->assertCreated();

    Queue::assertPushed(MatchSpecialistsJob::class);
});

it('creates order without photos and optional fields', function () {
    Event::fake([OrderPublished::class]);

    $this->actingAs($this->client, 'sanctum')
        ->postJson('/api/v1/orders', [
            'category_id' => $this->leaf->id,
            'city_id' => $this->city->id,
            'title' => 'Починить кран',
            'description' => 'Течёт кран на кухне.',
            'urgency' => 'flexible',
        ])
        ->assertCreated()
        ->assertJsonPath('data.budget_tjs', null)
        ->assertJsonPath('data.location', null)
        ->assertJsonPath('data.attachments', []);
});

it('requires auth to create an order', function () {
    $this->postJson('/api/v1/orders', orderPayload($this->leaf, $this->city))
        ->assertStatus(401);
});

it('validates order payload', function () {
    $this->actingAs($this->client, 'sanctum')
        ->postJson('/api/v1/orders', orderPayload($this->leaf, $this->city, [
            'title' => str_repeat('а', 201),
            'urgency' => 'tomorrow',
        ]))
        ->assertStatus(422)
        ->assertJsonValidationErrors(['title', 'urgency']);

    // Категория должна быть листом.
    $this->actingAs($this->client, 'sanctum')
        ->postJson('/api/v1/orders', orderPayload($this->root, $this->city))
        ->assertStatus(422)
        ->assertJsonValidationErrors(['category_id']);

    // Район должен относиться к городу.
    $foreignDistrict = District::factory()->create();
    $this->actingAs($this->client, 'sanctum')
        ->postJson('/api/v1/orders', orderPayload($this->leaf, $this->city, [
            'district_id' => $foreignDistrict->id,
        ]))
        ->assertStatus(422)
        ->assertJsonValidationErrors(['district_id']);

    // Не более 5 фото.
    $photos = [];
    for ($i = 0; $i < 6; $i++) {
        $photos[] = UploadedFile::fake()->image("p{$i}.jpg");
    }
    $this->actingAs($this->client, 'sanctum')
        ->post('/api/v1/orders', orderPayload($this->leaf, $this->city, ['photos' => $photos]), ['Accept' => 'application/json'])
        ->assertStatus(422)
        ->assertJsonValidationErrors(['photos']);
});

it('rejects an order in a root category', function () {
    // Корневая категория — группировка: своих цен у неё нет.
    $emptyRoot = Category::factory()->create(['parent_id' => null]);

    $this->actingAs($this->client, 'sanctum')
        ->postJson('/api/v1/orders', orderPayload($emptyRoot, $this->city))
        ->assertStatus(422)
        ->assertJsonValidationErrors(['category_id']);
});

it('rejects an order in a deactivated category', function () {
    $inactive = Category::factory()->create(['is_active' => false]);

    $this->actingAs($this->client, 'sanctum')
        ->postJson('/api/v1/orders', orderPayload($inactive, $this->city))
        ->assertStatus(422)
        ->assertJsonValidationErrors(['category_id']);
});

it('limits order creation to the configured rate limit', function () {
    Queue::fake();

    $limit = (int) config('profi.rate_limits.orders_per_minute', 10);

    for ($i = 0; $i < $limit; $i++) {
        $this->actingAs($this->client, 'sanctum')
            ->postJson('/api/v1/orders', orderPayload($this->leaf, $this->city))
            ->assertCreated();
    }

    $this->actingAs($this->client, 'sanctum')
        ->postJson('/api/v1/orders', orderPayload($this->leaf, $this->city))
        ->assertStatus(429);
});

it('lists my orders with pagination', function () {
    Order::factory()->count(3)->create(['client_id' => $this->client->id]);
    Order::factory()->create(); // чужой заказ

    $response = $this->actingAs($this->client, 'sanctum')
        ->getJson('/api/v1/orders/my');

    $response->assertOk()
        ->assertJsonCount(3, 'data')
        ->assertJsonPath('meta.total', 3)
        ->assertJsonPath('meta.per_page', 20);
});
