<?php

declare(strict_types=1);

use App\Modules\Auth\Models\User;
use App\Modules\Chat\Models\Chat;
use App\Modules\Chat\Models\ChatMessage;
use App\Support\Contracts\PushNotifierInterface;
use Laravel\Sanctum\Sanctum;
use Tests\Feature\Chat\Support\FakePushNotifier;

/*
| B-L1: 403 как оракул существования в модуле Chat.
| Чужой чат — 404 (как будто не существует), участник работает как раньше.
*/

beforeEach(function (): void {
    $this->fakePush = new FakePushNotifier;
    $this->app->instance(PushNotifierInterface::class, $this->fakePush);
});

it('hides a foreign chat as not found for reads and writes', function (): void {
    $chat = Chat::factory()->create();
    $stranger = User::factory()->create();

    Sanctum::actingAs($stranger);

    $this->getJson('/api/v1/chats/'.$chat->id.'/messages')->assertNotFound();
    $this->postJson('/api/v1/chats/'.$chat->id.'/messages', ['body' => 'Привет'])->assertNotFound();

    // Ничего не создано и ничего не прочитано.
    expect(ChatMessage::query()->count())->toBe(0);
});

it('keeps the chat available for its participants', function (): void {
    $client = User::factory()->create();
    $specialist = User::factory()->specialist()->create();
    $chat = Chat::factory()->create([
        'client_id' => $client->id,
        'specialist_id' => $specialist->id,
    ]);

    Sanctum::actingAs($client);

    $this->getJson('/api/v1/chats/'.$chat->id.'/messages')->assertOk();
    $this->postJson('/api/v1/chats/'.$chat->id.'/messages', ['body' => 'Когда приедете?'])
        ->assertCreated();

    expect(ChatMessage::query()->count())->toBe(1);
});

it('hides a foreign chat before the body validation', function (): void {
    $chat = Chat::factory()->create();
    $stranger = User::factory()->create();

    Sanctum::actingAs($stranger);

    // Пустое тело не должно выдавать 422 по существующему чату — только 404.
    $this->postJson('/api/v1/chats/'.$chat->id.'/messages', ['body' => ''])
        ->assertNotFound();
});
