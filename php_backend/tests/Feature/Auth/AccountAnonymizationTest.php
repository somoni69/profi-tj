<?php

declare(strict_types=1);

use App\Enums\OrderStatus;
use App\Enums\PurchaseStatus;
use App\Modules\Auth\Models\User;
use App\Modules\Billing\Models\Purchase;
use App\Modules\Chat\Models\Chat;
use App\Modules\Chat\Models\ChatMessage;
use App\Modules\Orders\Models\Order;
use App\Modules\Orders\Models\OrderAttachment;
use App\Modules\Reviews\Models\Review;
use Illuminate\Support\Facades\Storage;
use Laravel\Sanctum\Sanctum;

/*
| H9 (аудит 27.11.2026): DELETE /auth/account обезличивает UGC
| (заказы, отзывы, чаты) и закрывает открытые заявки на оплату —
| api-contract.md:16, Guideline 5.1.1.
*/

it('anonymizes orders, reviews, chat messages and closes pending purchases on account deletion', function (): void {
    Storage::fake('public_media');

    $client = User::factory()->create();

    $order = Order::factory()->create([
        'client_id' => $client->id,
        'address_text' => 'ул. Рудаки 10, кв 5',
        'location_latitude' => '38.5598000',
        'location_longitude' => '68.7870000',
    ]);
    $attachment = OrderAttachment::factory()->create(['order_id' => $order->id]);

    $review = Review::factory()->create([
        'client_id' => $client->id,
        'comment' => 'Мой номер +992901234567, звоните',
    ]);

    $chat = Chat::factory()->create();
    $message = ChatMessage::factory()->create([
        'chat_id' => $chat->id,
        'sender_id' => $client->id,
        'body' => 'Звоните +992901234567',
    ]);

    $purchase = Purchase::factory()->create(['user_id' => $client->id, 'comment' => 'Карта на 4821']);

    Sanctum::actingAs($client);

    $this->deleteJson('/api/v1/auth/account')->assertNoContent();

    $freshOrder = $order->fresh();
    expect($freshOrder->address_text)->toBeNull()
        ->and($freshOrder->location_latitude)->toBeNull()
        ->and($freshOrder->location_longitude)->toBeNull()
        ->and($freshOrder->title)->toBe($order->title)
        ->and($freshOrder->description)->toBe($order->description)
        ->and($freshOrder->status)->toBe(OrderStatus::Cancelled)
        ->and(OrderAttachment::query()->find($attachment->id))->toBeNull();

    $freshReview = $review->fresh();
    expect($freshReview->comment)->toBeNull()
        ->and($freshReview->rating)->toBe($review->rating);

    expect($message->fresh()->body)->toBe('[сообщение удалено]');

    expect($purchase->fresh()->status)->toBe(PurchaseStatus::Rejected)
        ->and($purchase->fresh()->comment)->toBeNull();
});

it('keeps other users UGC intact on account deletion', function (): void {
    Storage::fake('public_media');

    $client = User::factory()->create();
    $other = User::factory()->create();

    $otherOrder = Order::factory()->create([
        'client_id' => $other->id,
        'address_text' => 'ул. Айни 1',
    ]);
    $otherReview = Review::factory()->create([
        'client_id' => $other->id,
        'comment' => 'Всё отлично',
    ]);

    Sanctum::actingAs($client);

    $this->deleteJson('/api/v1/auth/account')->assertNoContent();

    expect($otherOrder->fresh()->address_text)->toBe('ул. Айни 1')
        ->and($otherReview->fresh()->comment)->toBe('Всё отлично');
});
