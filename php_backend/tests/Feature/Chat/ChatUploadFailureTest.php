<?php

declare(strict_types=1);

use App\Modules\Chat\Models\Chat;
use App\Modules\Chat\Models\ChatMessage;
use Illuminate\Contracts\Filesystem\Filesystem;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Storage;

it('creates no message when the attachment cannot be stored', function (): void {
    $chat = Chat::factory()->create();

    $disk = Mockery::mock(Filesystem::class);
    $disk->shouldReceive('putFileAs')->once()->andReturn(false);
    Storage::set('public_media', $disk);

    $this->actingAs($chat->client, 'sanctum')
        ->post('/api/v1/chats/'.$chat->id.'/messages', [
            'attachment' => UploadedFile::fake()->image('a.jpg'),
        ], ['Accept' => 'application/json'])
        ->assertStatus(422)
        ->assertJsonValidationErrors(['attachment']);

    expect(ChatMessage::query()->count())->toBe(0);
});
