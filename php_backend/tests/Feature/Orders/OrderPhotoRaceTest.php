<?php

declare(strict_types=1);

use App\Modules\Auth\Models\User;
use App\Modules\Catalog\Models\Category;
use App\Modules\Catalog\Models\City;
use App\Modules\Orders\Events\OrderPublished;
use App\Modules\Orders\Jobs\MatchSpecialistsJob;
use App\Modules\Orders\Models\IdempotencyRecord;
use App\Modules\Orders\Models\Order;
use App\Modules\Orders\Services\IdempotencyStore;
use Illuminate\Database\Events\TransactionRolledBack;
use Illuminate\Http\UploadedFile;
use Illuminate\Queue\Events\JobProcessing;
use Illuminate\Support\Facades\Event;
use Illuminate\Support\Facades\Queue;
use Illuminate\Support\Facades\Storage;

/*
| Два одновременных POST /orders с одним Idempotency-Key: проигравший создал
| заказ, загрузил фото и откатился на уникальном ключе. Его файлы не должны
| остаться в бакете, а мастера — получить push о несуществующем заказе.
*/

it('removes the photos of the order that lost the race', function (string $winnerTitle, int $status): void {
    Storage::fake('public_media');

    $client = User::factory()->create();
    $payload = [
        'category_id' => Category::factory()->create()->id,
        'city_id' => City::factory()->create()->id,
        'title' => 'Починить кран',
        'description' => 'Течёт на кухне',
        'urgency' => 'today',
    ];

    $writeWinner = fn () => IdempotencyRecord::query()->create([
        'user_id' => $client->id,
        'idempotency_key' => hash('sha256', IdempotencyStore::OP_ORDER_CREATE.'|photo-race-0001'),
        'operation' => IdempotencyStore::OP_ORDER_CREATE,
        'fingerprint' => IdempotencyStore::fingerprint(
            IdempotencyStore::OP_ORDER_CREATE,
            IdempotencyStore::orderCreatePayload([...$payload, 'title' => $winnerTitle]),
        ),
        'http_status' => 201,
        'response_body' => ['data' => ['id' => 'winner']],
        'created_at' => now(),
    ]);

    // Запись победителя вызывает конфликт ключа, стирается вместе с откатом
    // проигравшего и появляется снова — уже как чужой коммит.
    $conflict = false;
    Event::listen(OrderPublished::class, function () use ($writeWinner, &$conflict): void {
        expect(Storage::disk('public_media')->allFiles())->toHaveCount(2);

        $conflict = true;
        $writeWinner();
    });
    Event::listen(TransactionRolledBack::class, function () use ($writeWinner, &$conflict): void {
        if ($conflict) {
            $conflict = false;
            $writeWinner();
        }
    });

    $matching = 0;
    Queue::before(function (JobProcessing $event) use (&$matching): void {
        if ($event->job->resolveName() === MatchSpecialistsJob::class) {
            $matching++;
        }
    });

    $response = $this->actingAs($client, 'sanctum')
        ->post('/api/v1/orders', [
            ...$payload,
            'photos' => [UploadedFile::fake()->image('a.jpg'), UploadedFile::fake()->image('b.jpg')],
        ], ['Accept' => 'application/json', 'Idempotency-Key' => 'photo-race-0001'])
        ->assertStatus($status);

    if ($status === 201) {
        $response->assertHeader('Idempotent-Replay', 'true')->assertJsonPath('data.id', 'winner');
    } else {
        $response->assertJsonValidationErrors(['Idempotency-Key']);
    }

    expect(Order::query()->count())->toBe(0)
        ->and(Storage::disk('public_media')->allFiles())->toBe([])
        ->and($matching)->toBe(0);
})->with([
    'same body is a replay' => ['Починить кран', 201],
    'another body is a conflict' => ['Другой заказ', 422],
]);
