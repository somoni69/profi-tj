<?php

declare(strict_types=1);

use App\Modules\Auth\Models\User;
use App\Modules\Chat\Contracts\ChatServiceInterface;
use App\Modules\Chat\DTOs\BidChat;
use App\Modules\Chat\Models\Chat;
use App\Modules\Chat\Models\ChatMessage;
use App\Modules\Orders\Models\Order;
use App\Modules\Orders\Models\OrderBid;
use App\Support\Contracts\PushNotifierInterface;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Storage;
use Laravel\Sanctum\Sanctum;
use Tests\Feature\Chat\Support\FakePushNotifier;

/*
| Wave-2 (агент H): модуль Chat — открытие чата по отклику, список,
| сообщения, read-markers, доступ только участников, push собеседнику.
*/

beforeEach(function (): void {
    $this->fakePush = new FakePushNotifier;
    $this->app->instance(PushNotifierInterface::class, $this->fakePush);
});

it('opens a chat for a bid idempotently', function (): void {
    $order = Order::factory()->create();
    $bid = OrderBid::factory()->for($order)->create();

    $service = app(ChatServiceInterface::class);
    $chat = new BidChat($order->id, $order->client_id, $bid->specialist_id);

    $first = $service->openForBid($chat);
    $second = $service->openForBid($chat);

    expect($second->id)->toBe($first->id)
        ->and($first->order_id)->toBe($order->id)
        ->and($first->client_id)->toBe($order->client_id)
        ->and($first->specialist_id)->toBe($bid->specialist_id)
        ->and(Chat::query()->count())->toBe(1);
});

it('lists only chats of the authenticated client with interlocutor, last message and unread count', function (): void {
    $client = User::factory()->create(['name' => 'Клиент']);
    $specialist = User::factory()->specialist()->create(['name' => 'Усто']);
    $order = Order::factory()->for($client, 'client')->create(['title' => 'Починить кран']);
    $chat = Chat::factory()->for($order)->create([
        'client_id' => $client->id,
        'specialist_id' => $specialist->id,
        'last_message_at' => now(),
    ]);

    ChatMessage::factory()->for($chat)->create([
        'sender_id' => $specialist->id,
        'body' => 'Здравствуйте!',
        'created_at' => now()->subMinutes(10),
    ]);
    ChatMessage::factory()->for($chat)->create([
        'sender_id' => $client->id,
        'body' => 'Привет',
        'created_at' => now()->subMinutes(5),
    ]);
    $last = ChatMessage::factory()->for($chat)->create([
        'sender_id' => $specialist->id,
        'body' => 'Приеду завтра',
        'created_at' => now()->subMinute(),
    ]);

    // Чужой чат не должен попасть в список.
    Chat::factory()->create();

    Sanctum::actingAs($client);

    $response = $this->getJson('/api/v1/chats')->assertOk();

    $response->assertJsonCount(1, 'data')
        ->assertJsonPath('data.0.id', $chat->id)
        ->assertJsonPath('data.0.order.id', $order->id)
        ->assertJsonPath('data.0.order.title', 'Починить кран')
        ->assertJsonPath('data.0.interlocutor.id', $specialist->id)
        ->assertJsonPath('data.0.interlocutor.name', 'Усто')
        ->assertJsonPath('data.0.last_message.body', 'Приеду завтра')
        ->assertJsonPath('data.0.last_message.has_attachment', false)
        ->assertJsonPath('data.0.last_message.sender_id', $specialist->id)
        ->assertJsonPath('data.0.unread_count', 2);

    expect($last->id)->toBeString();
});

it('lists chats for the specialist with the client as interlocutor', function (): void {
    $client = User::factory()->create(['name' => 'Заказчица']);
    $specialist = User::factory()->specialist()->create();
    $chat = Chat::factory()->create([
        'client_id' => $client->id,
        'specialist_id' => $specialist->id,
    ]);

    Sanctum::actingAs($specialist);

    $this->getJson('/api/v1/chats')
        ->assertOk()
        ->assertJsonPath('data.0.id', $chat->id)
        ->assertJsonPath('data.0.interlocutor.id', $client->id)
        ->assertJsonPath('data.0.interlocutor.name', 'Заказчица')
        ->assertJsonPath('data.0.unread_count', 0);
});

it('returns a paginated envelope for the chat list', function (): void {
    $client = User::factory()->create();
    Chat::factory()->count(25)->create(['client_id' => $client->id]);

    Sanctum::actingAs($client);

    $response = $this->getJson('/api/v1/chats')->assertOk();

    $response->assertJsonCount(20, 'data')
        ->assertJsonStructure([
            'data',
            'links' => ['first', 'last', 'prev', 'next'],
            'meta' => ['current_page', 'last_page', 'per_page', 'total'],
        ])
        ->assertJsonPath('meta.current_page', 1)
        ->assertJsonPath('meta.per_page', 20)
        ->assertJsonPath('meta.total', 25)
        ->assertJsonPath('meta.last_page', 2);
});

it('finds a thread beyond the first page by specialist_id filter', function (): void {
    $client = User::factory()->create();
    $specialist = User::factory()->specialist()->create();
    $target = Chat::factory()->create([
        'client_id' => $client->id,
        'specialist_id' => $specialist->id,
    ]);
    // 25 чужих тредов того же клиента вытесняют целевой за первую страницу.
    Chat::factory()->count(25)->create(['client_id' => $client->id]);

    Sanctum::actingAs($client);

    $this->getJson('/api/v1/chats?specialist_id='.$specialist->id)
        ->assertOk()
        ->assertJsonCount(1, 'data')
        ->assertJsonPath('data.0.id', $target->id)
        ->assertJsonPath('meta.total', 1);
});

it('finds a thread by order_id filter', function (): void {
    $client = User::factory()->create();
    $order = Order::factory()->for($client, 'client')->create();
    $target = Chat::factory()->for($order)->create(['client_id' => $client->id]);
    Chat::factory()->count(25)->create(['client_id' => $client->id]);

    Sanctum::actingAs($client);

    $this->getJson('/api/v1/chats?order_id='.$order->id)
        ->assertOk()
        ->assertJsonCount(1, 'data')
        ->assertJsonPath('data.0.id', $target->id);
});

it('does not leak a thread to a non-participant filtering by specialist_id', function (): void {
    $client = User::factory()->create();
    $specialist = User::factory()->specialist()->create();
    Chat::factory()->create([
        'client_id' => $client->id,
        'specialist_id' => $specialist->id,
    ]);
    $stranger = User::factory()->create();

    Sanctum::actingAs($stranger);

    $this->getJson('/api/v1/chats?specialist_id='.$specialist->id)
        ->assertOk()
        ->assertJsonCount(0, 'data')
        ->assertJsonPath('meta.total', 0);
});

it('rejects a non-uuid chat list filter with 422', function (): void {
    Sanctum::actingAs(User::factory()->create());

    $this->getJson('/api/v1/chats?specialist_id=not-a-uuid')
        ->assertStatus(422)
        ->assertJsonValidationErrors('specialist_id');
});

it('limits chat messages to the configured rate limit', function (): void {
    $client = User::factory()->create();
    $chat = Chat::factory()->create(['client_id' => $client->id]);

    Sanctum::actingAs($client);

    $limit = (int) config('profi.rate_limits.chat_messages_per_minute', 20);

    for ($i = 0; $i < $limit; $i++) {
        $this->postJson('/api/v1/chats/'.$chat->id.'/messages', ['body' => "Сообщение {$i}"])
            ->assertCreated();
    }

    $this->postJson('/api/v1/chats/'.$chat->id.'/messages', ['body' => 'Ещё одно'])
        ->assertStatus(429);
});

it('paginates messages and marks incoming as read but not own', function (): void {
    $client = User::factory()->create();
    $specialist = User::factory()->specialist()->create();
    $chat = Chat::factory()->create([
        'client_id' => $client->id,
        'specialist_id' => $specialist->id,
    ]);

    $incoming = ChatMessage::factory()->for($chat)->count(35)->sequence(
        fn ($sequence) => [
            'sender_id' => $specialist->id,
            'created_at' => now()->subMinutes(40 - $sequence->index),
        ],
    )->create();
    $own = ChatMessage::factory()->for($chat)->create([
        'sender_id' => $client->id,
        'created_at' => now()->subMinutes(2),
    ]);

    Sanctum::actingAs($client);

    $this->getJson('/api/v1/chats/'.$chat->id.'/messages')
        ->assertOk()
        ->assertJsonCount(20, 'data')
        ->assertJsonPath('meta.per_page', 20)
        ->assertJsonPath('meta.total', 36)
        ->assertJsonPath('meta.last_page', 2);

    expect($incoming->every(fn (ChatMessage $m): bool => $m->fresh()->read_at !== null))->toBeTrue()
        ->and($own->fresh()->read_at)->toBeNull();
});

it('hides a foreign chat from non-participants', function (): void {
    $chat = Chat::factory()->create();
    $stranger = User::factory()->create();

    Sanctum::actingAs($stranger);

    // Чужой чат — 404, а не 403: 403 подтверждал бы существование (B-L1).
    $this->getJson('/api/v1/chats/'.$chat->id.'/messages')->assertNotFound();
    $this->postJson('/api/v1/chats/'.$chat->id.'/messages', ['body' => 'Привет'])->assertNotFound();

    expect(ChatMessage::query()->count())->toBe(0);
});

it('sends a message, bumps last_message_at and pushes the interlocutor', function (): void {
    $client = User::factory()->create();
    $specialist = User::factory()->specialist()->create();
    $chat = Chat::factory()->create([
        'client_id' => $client->id,
        'specialist_id' => $specialist->id,
        'last_message_at' => null,
    ]);

    Sanctum::actingAs($client);

    $this->postJson('/api/v1/chats/'.$chat->id.'/messages', ['body' => 'Когда сможете приехать?'])
        ->assertCreated()
        ->assertJsonPath('data.sender_id', $client->id)
        ->assertJsonPath('data.body', 'Когда сможете приехать?')
        ->assertJsonPath('data.read_at', null);

    expect($chat->fresh()->last_message_at)->not->toBeNull()
        ->and(ChatMessage::query()->count())->toBe(1)
        ->and($this->fakePush->sent)->toHaveCount(1)
        ->and($this->fakePush->sent[0]['user_id'])->toBe($specialist->id)
        ->and($this->fakePush->sent[0]['data']['chat_id'])->toBe($chat->id)
        ->and($this->fakePush->sent[0]['data']['order_id'])->toBe($chat->order_id);
});

it('pushes the client when the specialist sends a message', function (): void {
    $client = User::factory()->create();
    $specialist = User::factory()->specialist()->create();
    $chat = Chat::factory()->create([
        'client_id' => $client->id,
        'specialist_id' => $specialist->id,
    ]);

    Sanctum::actingAs($specialist);

    $this->postJson('/api/v1/chats/'.$chat->id.'/messages', ['body' => 'Выезжаю'])->assertCreated();

    expect($this->fakePush->sent)->toHaveCount(1)
        ->and($this->fakePush->sent[0]['user_id'])->toBe($client->id);
});

it('pushes the interlocutor in their own locale (tg)', function (): void {
    $client = User::factory()->create(['locale' => 'tg']);
    $specialist = User::factory()->specialist()->create(['locale' => 'ru']);
    $chat = Chat::factory()->create([
        'client_id' => $client->id,
        'specialist_id' => $specialist->id,
    ]);

    Sanctum::actingAs($specialist);

    $this->postJson('/api/v1/chats/'.$chat->id.'/messages', ['body' => 'Выезжаю'])->assertCreated();

    expect($this->fakePush->sent)->toHaveCount(1)
        ->and($this->fakePush->sent[0]['user_id'])->toBe($client->id)
        ->and($this->fakePush->sent[0]['title'])->toBe('Паёми нав');
});

it('validates message body', function (mixed $body): void {
    $client = User::factory()->create();
    $chat = Chat::factory()->create(['client_id' => $client->id]);

    Sanctum::actingAs($client);

    $this->postJson('/api/v1/chats/'.$chat->id.'/messages', ['body' => $body])
        ->assertStatus(422)
        ->assertJsonValidationErrors('body');
})->with([
    'empty' => [''],
    'missing' => [null],
    'too long' => [str_repeat('а', 2001)],
]);

it('accepts a body of exactly 2000 characters', function (): void {
    $client = User::factory()->create();
    $chat = Chat::factory()->create(['client_id' => $client->id]);

    Sanctum::actingAs($client);

    $this->postJson('/api/v1/chats/'.$chat->id.'/messages', ['body' => str_repeat('а', 2000)])
        ->assertCreated();
});

it('exposes attachment_url only for messages with an attachment', function (): void {
    Storage::fake('public_media');

    $client = User::factory()->create();
    $chat = Chat::factory()->create(['client_id' => $client->id]);
    ChatMessage::factory()->for($chat)->create([
        'sender_id' => $chat->specialist_id,
        'attachment_s3_key' => 'chat/photo.jpg',
        'created_at' => now()->subMinute(),
    ]);
    ChatMessage::factory()->for($chat)->create([
        'sender_id' => $chat->specialist_id,
        'body' => 'без фото',
        'created_at' => now(),
    ]);

    Sanctum::actingAs($client);

    $response = $this->getJson('/api/v1/chats/'.$chat->id.'/messages')->assertOk();

    // Свежие сверху: сначала без фото, потом с фото.
    expect($response->json('data.0'))->not->toHaveKey('attachment_url')
        ->and($response->json('data.1.attachment_url'))
        ->toBe(Storage::disk('public_media')->url('chat/photo.jpg'))
        ->and($response->json('data.1'))->not->toHaveKey('attachment_s3_key');
});

it('accepts a photo-only message and stores the file on public_media', function (): void {
    Storage::fake('public_media');

    $client = User::factory()->create();
    $chat = Chat::factory()->create(['client_id' => $client->id]);

    Sanctum::actingAs($client);

    $response = $this->post(
        '/api/v1/chats/'.$chat->id.'/messages',
        ['attachment' => UploadedFile::fake()->image('photo.jpg', 800, 600)],
        ['Accept' => 'application/json'],
    );

    $response->assertCreated();

    $message = ChatMessage::query()->first();
    expect($message)->not->toBeNull()
        ->and($message->body)->toBe('')
        ->and($message->attachment_s3_key)->not->toBeNull();

    Storage::disk('public_media')->assertExists($message->attachment_s3_key);

    expect($response->json('data.attachment_url'))
        ->toBe(Storage::disk('public_media')->url($message->attachment_s3_key))
        ->and($this->fakePush->sent)->toHaveCount(1)
        ->and($this->fakePush->sent[0]['body'])->toBe('Фото');
});

it('accepts a message with both text and a photo', function (): void {
    Storage::fake('public_media');

    $client = User::factory()->create();
    $chat = Chat::factory()->create(['client_id' => $client->id]);

    Sanctum::actingAs($client);

    $response = $this->post(
        '/api/v1/chats/'.$chat->id.'/messages',
        [
            'body' => 'вот фото работы',
            'attachment' => UploadedFile::fake()->image('work.png', 800, 600),
        ],
        ['Accept' => 'application/json'],
    );

    $response->assertCreated()->assertJsonPath('data.body', 'вот фото работы');

    $message = ChatMessage::query()->first();
    expect($message->attachment_s3_key)->not->toBeNull();
    Storage::disk('public_media')->assertExists($message->attachment_s3_key);
    expect($this->fakePush->sent[0]['body'])->toBe('вот фото работы');
});

it('rejects a non-image or oversized attachment', function (): void {
    Storage::fake('public_media');

    $client = User::factory()->create();
    $chat = Chat::factory()->create(['client_id' => $client->id]);

    Sanctum::actingAs($client);

    $this->post(
        '/api/v1/chats/'.$chat->id.'/messages',
        ['attachment' => UploadedFile::fake()->create('notes.txt', 10)],
        ['Accept' => 'application/json'],
    )->assertStatus(422)->assertJsonValidationErrors('attachment');

    $this->post(
        '/api/v1/chats/'.$chat->id.'/messages',
        ['attachment' => UploadedFile::fake()->image('huge.jpg')->size(6 * 1024)],
        ['Accept' => 'application/json'],
    )->assertStatus(422)->assertJsonValidationErrors('attachment');

    expect(ChatMessage::query()->count())->toBe(0);
});

it('hides a foreign chat from a photo sender as well', function (): void {
    Storage::fake('public_media');

    $chat = Chat::factory()->create();
    $stranger = User::factory()->create();

    Sanctum::actingAs($stranger);

    $this->post(
        '/api/v1/chats/'.$chat->id.'/messages',
        [
            'body' => 'чужое фото',
            'attachment' => UploadedFile::fake()->image('foreign.jpg'),
        ],
        ['Accept' => 'application/json'],
    )->assertNotFound();

    expect(Storage::disk('public_media')->allFiles())->toBe([]);
});

it('marks a photo-only last message with has_attachment in the thread list', function (): void {
    $client = User::factory()->create();
    $specialist = User::factory()->specialist()->create();
    $chat = Chat::factory()->create([
        'client_id' => $client->id,
        'specialist_id' => $specialist->id,
        'last_message_at' => now(),
    ]);
    ChatMessage::factory()->for($chat)->create([
        'sender_id' => $specialist->id,
        'body' => '',
        'attachment_s3_key' => 'chat/photo.jpg',
        'created_at' => now(),
    ]);

    Sanctum::actingAs($client);

    // body — легаси-фолбэк «Фото» для клиентов без локализации превью;
    // has_attachment — сигнал показать локализованное слово.
    $this->getJson('/api/v1/chats')
        ->assertOk()
        ->assertJsonPath('data.0.last_message.body', 'Фото')
        ->assertJsonPath('data.0.last_message.has_attachment', true);
});

it('requires authentication for chat endpoints', function (): void {
    $chat = Chat::factory()->create();

    $this->getJson('/api/v1/chats')->assertUnauthorized();
    $this->getJson('/api/v1/chats/'.$chat->id.'/messages')->assertUnauthorized();
    $this->postJson('/api/v1/chats/'.$chat->id.'/messages', ['body' => 'hi'])->assertUnauthorized();
});

it('keeps the message and answers 201 when the push fails', function (): void {
    $this->app->instance(PushNotifierInterface::class, new class implements PushNotifierInterface
    {
        public function send(User $user, string $title, string $body, array $data = []): void
        {
            throw new RuntimeException('push недоступен');
        }
    });
    $chat = Chat::factory()->create();
    Sanctum::actingAs(User::query()->findOrFail($chat->client_id));

    $this->postJson("/api/v1/chats/{$chat->id}/messages", ['body' => 'Привет'])->assertCreated();

    expect(ChatMessage::query()->where('chat_id', $chat->id)->count())->toBe(1);
});
