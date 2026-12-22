<?php

declare(strict_types=1);

use App\Enums\BidStatus;
use App\Enums\OrderStatus;
use App\Modules\Billing\Contracts\WalletServiceInterface;
use App\Modules\Orders\Jobs\SendPushJob;
use App\Modules\Orders\Models\Order;
use App\Modules\Orders\Models\OrderBid;
use Illuminate\Support\Facades\Queue;
use Tests\Feature\Orders\Support\FakeWalletService;

/*
| orders:cancel-stale — брошенный заказ не должен держать деньги мастеров.
*/

beforeEach(function () {
    $this->wallet = new FakeWalletService;
    $this->app->instance(WalletServiceInterface::class, $this->wallet);

    Queue::fake();
});

it('cancels an abandoned order and refunds bids without opened contacts', function () {
    $order = Order::factory()->create(['created_at' => now()->subDays(8)]);
    $sent = OrderBid::factory()->create(['order_id' => $order->id, 'status' => BidStatus::Sent]);
    $opened = OrderBid::factory()->create(['order_id' => $order->id, 'status' => BidStatus::ContactsExchanged]);

    $this->artisan('orders:cancel-stale')->assertSuccessful();

    expect($order->refresh()->status)->toBe(OrderStatus::Cancelled)
        ->and($sent->refresh()->status)->toBe(BidStatus::Refunded)
        ->and($opened->refresh()->status)->toBe(BidStatus::ContactsExchanged)
        ->and($this->wallet->callsOf('refundBid'))->toHaveCount(1);

    Queue::assertPushed(SendPushJob::class, fn (SendPushJob $job): bool => $job->user->id === $order->client_id
        && $job->data['type'] === 'order_expired');
});

it('leaves fresh and in-progress orders alone', function () {
    $fresh = Order::factory()->create(['created_at' => now()->subDays(6)]);
    $working = Order::factory()->create([
        'created_at' => now()->subDays(30),
        'status' => OrderStatus::InProgress,
    ]);

    $this->artisan('orders:cancel-stale')->assertSuccessful();

    expect($fresh->refresh()->status)->toBe(OrderStatus::Published)
        ->and($working->refresh()->status)->toBe(OrderStatus::InProgress)
        ->and($this->wallet->callsOf('refundBid'))->toBe([]);

    Queue::assertNothingPushed();
});

it('honours the configured term', function () {
    config(['profi.orders.stale_after_days' => 30]);
    $order = Order::factory()->create(['created_at' => now()->subDays(8)]);

    $this->artisan('orders:cancel-stale')->assertSuccessful();

    expect($order->refresh()->status)->toBe(OrderStatus::Published);
});
