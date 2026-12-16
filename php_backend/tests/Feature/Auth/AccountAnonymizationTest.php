<?php

declare(strict_types=1);

use App\Enums\OrderStatus;
use App\Enums\WalletTransactionType;
use App\Modules\Auth\Models\User;
use App\Modules\Billing\Models\Wallet;
use App\Modules\Billing\Models\WalletTransaction;
use App\Modules\Chat\Models\Chat;
use App\Modules\Chat\Models\ChatMessage;
use App\Modules\Orders\Models\Order;
use App\Modules\Orders\Models\OrderAttachment;
use App\Modules\Reviews\Models\Review;
use Illuminate\Support\Facades\Storage;
use Laravel\Sanctum\Sanctum;

/*
| H9 (аудит 27.11.2026): DELETE /auth/account обезличивает UGC
| (заказы, отзывы, чаты) и закрывает кошелёк через ledger —
| api-contract.md:16, Guideline 5.1.1.
*/

it('anonymizes orders, reviews, chat messages and closes the wallet on account deletion', function (): void {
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

    Wallet::factory()->create([
        'user_id' => $client->id,
        'balance_tjs' => '50.00',
        'bonus_balance_tjs' => '100.00',
    ]);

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

    $wallet = Wallet::query()->where('user_id', $client->id)->first();
    expect($wallet->balance_tjs)->toBe('0.00')
        ->and($wallet->bonus_balance_tjs)->toBe('0.00');

    // Ledger неизменяем: closure — две строки (bonus списан первым + real).
    $closure = WalletTransaction::query()
        ->where('user_id', $client->id)
        ->where('type', WalletTransactionType::AccountClosure)
        ->orderBy('created_at')
        ->get();

    expect($closure)->toHaveCount(2)
        ->and($closure->first()->amount_tjs)->toBe('-100.00')
        ->and($closure->last()->amount_tjs)->toBe('-50.00');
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
