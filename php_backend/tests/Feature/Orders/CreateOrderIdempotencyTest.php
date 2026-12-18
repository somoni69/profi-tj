<?php

declare(strict_types=1);

use App\Modules\Auth\Models\User;
use App\Modules\Catalog\Models\Category;
use App\Modules\Catalog\Models\City;
use App\Modules\Orders\Events\OrderPublished;
use App\Modules\Orders\Jobs\MatchSpecialistsJob;
use App\Modules\Orders\Models\IdempotencyRecord;
use App\Modules\Orders\Models\Order;
use App\Modules\Orders\Models\OrderAttachment;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Event;
use Illuminate\Support\Facades\Queue;
use Illuminate\Support\Facades\Storage;

/*
| POST /orders с заголовком Idempotency-Key (аудит «Осталось» №6):
| обрыв ответа → клиент повторяет запрос → второй заказ создаваться не
| должен. Тот же ключ + то же тело → тот же заказ (replay), тот же ключ
| + другое тело → 422, ключ уникален в паре (пользователь, операция).
*/

function idempotentOrderPayload(Category $category, City $city, array $overrides = []): array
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
    Queue::fake();

    $this->root = Category::factory()->create(['parent_id' => null]);
    $this->leaf = Category::factory()->create(['parent_id' => $this->root->id]);
    $this->city = City::factory()->create();
    $this->client = User::factory()->create();
});

it('replays the same order for the same Idempotency-Key', function () {
    $headers = ['Idempotency-Key' => 'order-key-0001'];

    $first = $this->actingAs($this->client, 'sanctum')
        ->postJson('/api/v1/orders', idempotentOrderPayload($this->leaf, $this->city), $headers)
        ->assertCreated()
        ->assertHeader('Idempotent-Replay', 'false');

    $second = $this->actingAs($this->client, 'sanctum')
        ->postJson('/api/v1/orders', idempotentOrderPayload($this->leaf, $this->city), $headers)
        ->assertCreated()
        ->assertHeader('Idempotent-Replay', 'true');

    expect($second->json('data.id'))->toBe($first->json('data.id'))
        ->and($second->json())->toBe($first->json())
        // Заказ в базе один, запись об идемпотентности одна.
        ->and(Order::query()->count())->toBe(1)
        ->and(IdempotencyRecord::query()->count())->toBe(1)
        ->and(IdempotencyRecord::query()->sole()->operation)->toBe('orders.create');
});

it('dispatches OrderPublished only once when the key is replayed', function () {
    Event::fake([OrderPublished::class]);

    $headers = ['Idempotency-Key' => 'order-key-0002'];

    $this->actingAs($this->client, 'sanctum')
        ->postJson('/api/v1/orders', idempotentOrderPayload($this->leaf, $this->city), $headers)
        ->assertCreated();

    $this->actingAs($this->client, 'sanctum')
        ->postJson('/api/v1/orders', idempotentOrderPayload($this->leaf, $this->city), $headers)
        ->assertCreated()
        ->assertHeader('Idempotent-Replay', 'true');

    Event::assertDispatchedTimes(OrderPublished::class, 1);
});

it('queues the matching job only once when the key is replayed', function () {
    $headers = ['Idempotency-Key' => 'order-key-0003'];

    $this->actingAs($this->client, 'sanctum')
        ->postJson('/api/v1/orders', idempotentOrderPayload($this->leaf, $this->city), $headers)
        ->assertCreated();

    $this->actingAs($this->client, 'sanctum')
        ->postJson('/api/v1/orders', idempotentOrderPayload($this->leaf, $this->city), $headers)
        ->assertCreated()
        ->assertHeader('Idempotent-Replay', 'true');

    Queue::assertPushed(MatchSpecialistsJob::class, 1);
});

it('uploads the photos only once when the key is replayed', function () {
    $headers = ['Accept' => 'application/json', 'Idempotency-Key' => 'order-key-0004'];

    $this->actingAs($this->client, 'sanctum')
        ->post('/api/v1/orders', idempotentOrderPayload($this->leaf, $this->city, [
            'photos' => [UploadedFile::fake()->image('problem.jpg')],
        ]), $headers)
        ->assertCreated();

    $this->actingAs($this->client, 'sanctum')
        ->post('/api/v1/orders', idempotentOrderPayload($this->leaf, $this->city, [
            'photos' => [UploadedFile::fake()->image('problem.jpg')],
        ]), $headers)
        ->assertCreated()
        ->assertHeader('Idempotent-Replay', 'true');

    expect(Order::query()->count())->toBe(1)
        ->and(OrderAttachment::query()->count())->toBe(1)
        ->and(Storage::disk('public_media')->allFiles())->toHaveCount(1);
});

it('rejects the same Idempotency-Key when the order payload changes', function () {
    $headers = ['Idempotency-Key' => 'order-key-0005'];

    $this->actingAs($this->client, 'sanctum')
        ->postJson('/api/v1/orders', idempotentOrderPayload($this->leaf, $this->city), $headers)
        ->assertCreated();

    $this->actingAs($this->client, 'sanctum')
        ->postJson('/api/v1/orders', idempotentOrderPayload($this->leaf, $this->city, [
            'title' => 'Починить кран на кухне',
        ]), $headers)
        ->assertStatus(422)
        ->assertJsonValidationErrors(['Idempotency-Key']);

    expect(Order::query()->count())->toBe(1)
        ->and(Order::query()->sole()->title)->toBe('Установить кондиционер Gree 12');
});

it('creates separate orders for different Idempotency-Keys', function () {
    $first = $this->actingAs($this->client, 'sanctum')
        ->postJson('/api/v1/orders', idempotentOrderPayload($this->leaf, $this->city), [
            'Idempotency-Key' => 'order-key-0006',
        ])
        ->assertCreated()
        ->assertHeader('Idempotent-Replay', 'false');

    $second = $this->actingAs($this->client, 'sanctum')
        ->postJson('/api/v1/orders', idempotentOrderPayload($this->leaf, $this->city), [
            'Idempotency-Key' => 'order-key-0007',
        ])
        ->assertCreated()
        ->assertHeader('Idempotent-Replay', 'false');

    expect($second->json('data.id'))->not->toBe($first->json('data.id'))
        ->and(Order::query()->count())->toBe(2)
        ->and(IdempotencyRecord::query()->count())->toBe(2);
});

it('creates an order without an Idempotency-Key as before', function () {
    $response = $this->actingAs($this->client, 'sanctum')
        ->postJson('/api/v1/orders', idempotentOrderPayload($this->leaf, $this->city))
        ->assertCreated()
        ->assertHeader('Idempotent-Replay', 'false');

    expect($response->json('data.id'))->toBeUuidV7()
        ->and(Order::query()->count())->toBe(1)
        // Без ключа запись об идемпотентности не создаётся.
        ->and(IdempotencyRecord::query()->count())->toBe(0);
});

it('treats the same budget in a different format as the same order', function () {
    $headers = ['Idempotency-Key' => 'order-key-0008'];

    $first = $this->actingAs($this->client, 'sanctum')
        ->postJson('/api/v1/orders', idempotentOrderPayload($this->leaf, $this->city, [
            'budget_tjs' => '10',
        ]), $headers)
        ->assertCreated()
        ->assertHeader('Idempotent-Replay', 'false');

    $second = $this->actingAs($this->client, 'sanctum')
        ->postJson('/api/v1/orders', idempotentOrderPayload($this->leaf, $this->city, [
            'budget_tjs' => '10.00',
        ]), $headers)
        ->assertCreated()
        ->assertHeader('Idempotent-Replay', 'true');

    expect($second->json('data.id'))->toBe($first->json('data.id'))
        ->and(Order::query()->count())->toBe(1);
});

it('scopes the Idempotency-Key by user', function () {
    $other = User::factory()->create();
    $headers = ['Idempotency-Key' => 'order-key-0009'];

    $first = $this->actingAs($this->client, 'sanctum')
        ->postJson('/api/v1/orders', idempotentOrderPayload($this->leaf, $this->city), $headers)
        ->assertCreated();

    // Тот же ключ у другого пользователя — его собственная операция.
    $second = $this->actingAs($other, 'sanctum')
        ->postJson('/api/v1/orders', idempotentOrderPayload($this->leaf, $this->city), $headers)
        ->assertCreated()
        ->assertHeader('Idempotent-Replay', 'false');

    expect($second->json('data.id'))->not->toBe($first->json('data.id'))
        ->and(Order::query()->count())->toBe(2)
        ->and(IdempotencyRecord::query()->count())->toBe(2);
});

it('rejects a malformed Idempotency-Key', function () {
    $this->actingAs($this->client, 'sanctum')
        ->postJson('/api/v1/orders', idempotentOrderPayload($this->leaf, $this->city), [
            'Idempotency-Key' => 'short',
        ])
        ->assertStatus(422)
        ->assertJsonValidationErrors(['idempotency_key']);

    expect(Order::query()->count())->toBe(0)
        ->and(IdempotencyRecord::query()->count())->toBe(0);
});

it('does not treat a legacy record of another operation as a conflict', function () {
    // Запись до скоупа по операции (operation = null, сырой ключ) — так
    // выглядели отклики и открытия контактов до миграции 2026_12_04_000003.
    // Ключ от чужой операции не должен превращать создание заказа в 422.
    IdempotencyRecord::query()->create([
        'user_id' => $this->client->id,
        'idempotency_key' => 'legacy-key-01',
        'operation' => null,
        'fingerprint' => hash('sha256', json_encode([
            'operation' => 'orders.bids.store',
            'payload' => ['message' => 'Приеду сегодня'],
        ], JSON_UNESCAPED_UNICODE | JSON_THROW_ON_ERROR)),
        'http_status' => 201,
        'response_body' => ['data' => ['id' => 'legacy-order-id']],
        'created_at' => now(),
    ]);

    $this->actingAs($this->client, 'sanctum')
        ->postJson('/api/v1/orders', idempotentOrderPayload($this->leaf, $this->city), [
            'Idempotency-Key' => 'legacy-key-01',
        ])
        ->assertCreated()
        ->assertHeader('Idempotent-Replay', 'false');

    expect(Order::query()->count())->toBe(1)
        ->and(IdempotencyRecord::query()->count())->toBe(2);
});
