<?php

declare(strict_types=1);

use App\Modules\Auth\Models\User;
use App\Modules\Chat\Models\Chat;
use Laravel\Sanctum\Sanctum;

/*
| H2: chats.last_message_at NULL у чатов, открытых платным откликом, до первого
| сообщения. SQLite сортирует NULL в конец при DESC, PostgreSQL — в начало,
| поэтому в проде пустые чаты навсегда залипали наверху GET /chats.
| Порядок должен быть одинаковым на обоих драйверах.
*/

it('sorts chats with a null last_message_at after chats with a timestamp', function (): void {
    $client = User::factory()->create();

    $empty = Chat::factory()->create(['client_id' => $client->id, 'last_message_at' => null]);
    $older = Chat::factory()->create(['client_id' => $client->id, 'last_message_at' => now()->subDay()]);
    $newest = Chat::factory()->create(['client_id' => $client->id, 'last_message_at' => now()]);

    Sanctum::actingAs($client);

    $ids = collect($this->getJson('/api/v1/chats')->assertOk()->json('data'))
        ->pluck('id')
        ->all();

    expect($ids)->toBe([$newest->id, $older->id, $empty->id]);
});

it('orders the empty chat last even when it is the most recently created one', function (): void {
    $client = User::factory()->create();

    $withMessage = Chat::factory()->create([
        'client_id' => $client->id,
        'last_message_at' => now()->subHour(),
        'created_at' => now()->subHour(),
    ]);

    // Создан позже, но сообщений ещё нет.
    $empty = Chat::factory()->create([
        'client_id' => $client->id,
        'last_message_at' => null,
        'created_at' => now(),
    ]);

    Sanctum::actingAs($client);

    $ids = collect($this->getJson('/api/v1/chats')->assertOk()->json('data'))
        ->pluck('id')
        ->all();

    expect($ids)->toBe([$withMessage->id, $empty->id]);
});
