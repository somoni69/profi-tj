<?php

declare(strict_types=1);

use App\Enums\BidStatus;
use App\Enums\OrderStatus;
use App\Enums\WalletTransactionType;
use App\Modules\Auth\Models\User;
use App\Modules\Billing\Contracts\WalletServiceInterface;
use App\Modules\Billing\DTOs\BidCharge;
use App\Modules\Billing\Models\Wallet;
use App\Modules\Billing\Models\WalletTransaction;
use App\Modules\Orders\Models\Order;
use App\Modules\Orders\Models\OrderAttachment;
use App\Modules\Orders\Models\OrderBid;
use App\Modules\Specialist\Models\SpecialistPortfolioItem;
use Illuminate\Contracts\Filesystem\Filesystem;
use Illuminate\Support\Facades\Storage;
use Illuminate\Support\Str;
use Laravel\Sanctum\Sanctum;
use Tests\Feature\Specialist\Support\CreatesMasters;

/*
| Удаление аккаунта снимает живой заказ с ленты, возвращает неоплаченный
| контакт, прячет текст отклика и не обрывается на ошибке диска.
*/

it('cancels a live order, refunds an unopened bid, and leaves a finished order', function () {
    $wallets = app(WalletServiceInterface::class);
    $client = User::factory()->create();

    $live = Order::factory()->create([
        'client_id' => $client->id,
        'status' => OrderStatus::InProgress,
        'title' => 'Починить кран',
        'description' => 'Течёт смеситель',
    ]);
    $done = Order::factory()->create([
        'client_id' => $client->id,
        'status' => OrderStatus::Completed,
        'title' => 'Уже сделано',
        'description' => 'Описание остаётся',
    ]);

    $specialist = User::factory()->specialist()->create();
    $wallets->creditTopup($specialist, '100.00', (string) Str::uuid7(), 'test');
    $charge = $wallets->chargeForBid(new BidCharge(
        specialistId: $specialist->id,
        orderId: $live->id,
        amountTjs: '5.00',
        orderTitle: $live->title,
    ));
    $bid = OrderBid::factory()->create([
        'order_id' => $live->id,
        'specialist_id' => $specialist->id,
        'paid_amount_tjs' => '5.00',
        'wallet_transaction_id' => $charge->id,
        'status' => BidStatus::Sent,
        'message' => 'Приеду сегодня',
    ]);

    Sanctum::actingAs($client);

    $this->deleteJson('/api/v1/auth/account')->assertNoContent();

    expect($live->fresh()->status)->toBe(OrderStatus::Cancelled)
        ->and($live->fresh()->title)->toBe('Починить кран')
        ->and($live->fresh()->description)->toBe('Течёт смеситель')
        ->and($done->fresh()->status)->toBe(OrderStatus::Completed)
        ->and($done->fresh()->description)->toBe('Описание остаётся')
        ->and($bid->fresh()->status)->toBe(BidStatus::Refunded)
        ->and(Wallet::query()->where('user_id', $specialist->id)->first()->balance_tjs)->toBe('100.00');
});

it('redacts the specialist bid message and does not cancel the client order', function () {
    $client = User::factory()->create();
    $master = CreatesMasters::make();
    $order = Order::factory()->create([
        'client_id' => $client->id,
        'status' => OrderStatus::Published,
    ]);
    $bid = OrderBid::factory()->create([
        'order_id' => $order->id,
        'specialist_id' => $master->user_id,
        'message' => 'Звоните +992900000000',
        'wallet_transaction_id' => null,
        'status' => BidStatus::Sent,
    ]);

    Sanctum::actingAs($master->user);

    $this->deleteJson('/api/v1/auth/account')->assertNoContent();

    expect($bid->fresh()->message)->toBe('[сообщение удалено]')
        ->and($order->fresh()->status)->toBe(OrderStatus::Published);
});

it('still cancels the order and closes the wallet when public media delete throws', function () {
    $profile = CreatesMasters::make(['bio' => 'Звоните вечером']);
    $user = $profile->user;

    SpecialistPortfolioItem::factory()->create([
        'user_id' => $user->id,
        's3_key' => 'portfolio/boom.jpg',
    ]);

    $order = Order::factory()->create([
        'client_id' => $user->id,
        'status' => OrderStatus::Published,
        'title' => 'Кран',
        'description' => 'Течёт',
    ]);
    OrderAttachment::factory()->for($order)->create(['s3_key' => 'orders/boom.jpg']);

    $disk = Mockery::mock(Filesystem::class);
    $disk->shouldReceive('delete')->andThrow(new RuntimeException('disk down'));
    Storage::shouldReceive('disk')->with('public_media')->andReturn($disk);

    Sanctum::actingAs($user);

    $this->deleteJson('/api/v1/auth/account')->assertNoContent();

    expect($order->fresh()->status)->toBe(OrderStatus::Cancelled)
        ->and($order->fresh()->title)->toBe('Кран')
        ->and($order->fresh()->description)->toBe('Течёт')
        ->and($profile->fresh()->bio)->toBeNull()
        ->and(WalletTransaction::query()
            ->where('user_id', $user->id)
            ->where('type', WalletTransactionType::AccountClosure)
            ->exists())->toBeTrue();
});
