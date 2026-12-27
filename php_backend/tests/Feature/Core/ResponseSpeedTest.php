<?php

declare(strict_types=1);

use App\Modules\Auth\Models\User;
use App\Modules\Catalog\Models\City;
use App\Modules\Catalog\Models\District;
use App\Modules\Chat\Models\Chat;
use App\Modules\Chat\Models\ChatMessage;
use App\Support\Push\DeliverPushJob;
use Illuminate\Support\Facades\Queue;
use Laravel\Sanctum\Sanctum;

it('lets clients revalidate the public catalog by ETag', function (string $url): void {
    City::factory()->create();

    $first = $this->getJson($url)->assertOk();

    expect($first->headers->get('Cache-Control'))->toContain('public')->toContain('max-age=60');

    $etag = $first->headers->get('ETag');

    expect($etag)->not->toBeNull();

    $this->getJson($url, ['If-None-Match' => $etag])->assertStatus(304);
})->with([
    '/api/v1/catalog/categories',
    '/api/v1/catalog/cities',
]);

it('drops the cached cities when a district changes', function (): void {
    $city = City::factory()->create();

    $this->getJson('/api/v1/catalog/cities')->assertOk()->assertJsonCount(0, 'data.0.districts');

    District::factory()->create(['city_id' => $city->id]);

    $this->getJson('/api/v1/catalog/cities')->assertOk()->assertJsonCount(1, 'data.0.districts');
});

it('returns the latest message of each chat in the list', function (): void {
    $client = User::factory()->create();
    Sanctum::actingAs($client);

    foreach (['первый', 'второй'] as $name) {
        $chat = Chat::factory()->create(['client_id' => $client->id]);

        foreach ([2 => 'старое', 1 => 'новое'] as $minutesAgo => $text) {
            ChatMessage::factory()->create([
                'chat_id' => $chat->id,
                'sender_id' => $client->id,
                'body' => "{$name} {$text}",
                'created_at' => now()->subMinutes($minutesAgo),
            ]);
        }
    }

    $bodies = $this->getJson('/api/v1/chats')->assertOk()->json('data.*.last_message.body');

    expect($bodies)->toEqualCanonicalizing(['первый новое', 'второй новое']);
});

it('queues the chat push instead of sending it inside the request', function (): void {
    Queue::fake();

    $client = User::factory()->create();
    $chat = Chat::factory()->create(['client_id' => $client->id]);
    Sanctum::actingAs($client);

    $this->postJson('/api/v1/chats/'.$chat->id.'/messages', ['body' => 'Здравствуйте'])->assertCreated();

    Queue::assertPushed(DeliverPushJob::class, 1);
});
