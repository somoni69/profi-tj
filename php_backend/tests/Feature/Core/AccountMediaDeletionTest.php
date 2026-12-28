<?php

declare(strict_types=1);

use App\Modules\Auth\Models\User;
use App\Modules\Auth\Services\AccountService;
use App\Modules\Chat\Models\Chat;
use App\Modules\Chat\Models\ChatMessage;
use App\Modules\Orders\Models\Order;
use App\Modules\Orders\Models\OrderAttachment;
use App\Modules\Specialist\Models\SpecialistPortfolioItem;
use Illuminate\Contracts\Filesystem\Filesystem;
use Illuminate\Support\Facades\Storage;

/*
| Удаление аккаунта стирает ключи файлов из базы. Если бакет в этот момент
| отказал, повторить удаление может только очередь: ссылка /media/{ключ}
| иначе продолжала бы открывать фото удалённого пользователя.
*/

it('retries public media deletion when the bucket refuses the first time', function (): void {
    $user = User::factory()->specialist()->create();

    SpecialistPortfolioItem::factory()->create(['user_id' => $user->id, 's3_key' => 'portfolio/work.jpg']);
    $order = Order::factory()->create(['client_id' => $user->id]);
    OrderAttachment::factory()->for($order)->create(['s3_key' => 'orders/problem.jpg']);
    $chat = Chat::factory()->create(['order_id' => $order->id, 'client_id' => $user->id]);
    ChatMessage::factory()->create([
        'chat_id' => $chat->id,
        'sender_id' => $user->id,
        'attachment_s3_key' => 'chat/photo.jpg',
    ]);

    // Диск настроен с throw = false: отказ хранилища приходит как false.
    $attempts = [];
    $disk = Mockery::mock(Filesystem::class);
    $disk->shouldReceive('delete')->andReturnUsing(function (array $keys) use (&$attempts): bool {
        $first = false;

        foreach ($keys as $key) {
            $attempts[$key] = ($attempts[$key] ?? 0) + 1;
            $first = $first || $attempts[$key] === 1;
        }

        return ! $first;
    });
    Storage::shouldReceive('disk')->with('public_media')->andReturn($disk);

    app(AccountService::class)->deleteAccount($user);

    ksort($attempts);

    expect($attempts)->toBe([
        'chat/photo.jpg' => 2,
        'orders/problem.jpg' => 2,
        'portfolio/work.jpg' => 2,
    ]);
});
