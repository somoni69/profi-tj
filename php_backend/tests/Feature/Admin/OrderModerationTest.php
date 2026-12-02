<?php

declare(strict_types=1);

use App\Enums\BidStatus;
use App\Enums\OrderStatus;
use App\Filament\Resources\OrderResource\Pages\ListOrders;
use App\Filament\Resources\OrderResource\Pages\ViewOrder;
use App\Filament\Resources\OrderResource\RelationManagers\BidsRelationManager;
use App\Modules\Auth\Models\User;
use App\Modules\Billing\Contracts\WalletServiceInterface;
use App\Modules\Billing\DTOs\BidCharge;
use App\Modules\Billing\Models\Wallet;
use App\Modules\Catalog\Models\Category;
use App\Modules\Catalog\Models\City;
use App\Modules\Orders\Models\Order;
use App\Modules\Orders\Models\OrderBid;
use Illuminate\Support\Str;
use Livewire\Livewire;

/*
| Заказы: отмена админом, просмотр откликов, фильтры.
*/

beforeEach(function () {
    $this->actingAs(User::factory()->admin()->create());
});

it('cancels a published order via admin action', function () {
    $order = Order::factory()->create(['status' => OrderStatus::Published]);

    Livewire::test(ListOrders::class)
        ->callTableAction('cancel', $order)
        ->assertNotified();

    expect($order->fresh()->status)->toBe(OrderStatus::Cancelled);
});

it('refunds paid bids when admin cancels an order (C5: деньги не сгорают)', function () {
    $wallets = app(WalletServiceInterface::class);
    $category = Category::factory()->create(['lead_price_tjs' => '5.00']);
    $order = Order::factory()->create(['status' => OrderStatus::Published, 'category_id' => $category->id]);

    $makeChargedBid = function (BidStatus $status) use ($wallets, $order): OrderBid {
        $specialist = User::factory()->specialist()->create();
        $wallets->creditTopup($specialist, '100.00', (string) Str::uuid7(), 'test');
        $charge = $wallets->chargeForBid(new BidCharge(
            specialistId: $specialist->id,
            orderId: $order->id,
            amountTjs: '5.00',
            orderTitle: $order->title,
        ));

        return OrderBid::factory()->create([
            'order_id' => $order->id,
            'specialist_id' => $specialist->id,
            'paid_amount_tjs' => '5.00',
            'wallet_transaction_id' => $charge->id,
            'status' => $status,
        ]);
    };

    $sentBid = $makeChargedBid(BidStatus::Sent);
    $rejectedBid = $makeChargedBid(BidStatus::Rejected);

    Livewire::test(ListOrders::class)
        ->callTableAction('cancel', $order)
        ->assertNotified();

    expect($order->fresh()->status)->toBe(OrderStatus::Cancelled)
        ->and($sentBid->fresh()->status)->toBe(BidStatus::Refunded)
        ->and($rejectedBid->fresh()->status)->toBe(BidStatus::Refunded)
        ->and(Wallet::query()->where('user_id', $sentBid->specialist_id)->first()->balance_tjs)->toBe('100.00')
        ->and(Wallet::query()->where('user_id', $rejectedBid->specialist_id)->first()->balance_tjs)->toBe('100.00');
});

it('hides the cancel action for completed and cancelled orders', function () {
    $completed = Order::factory()->create(['status' => OrderStatus::Completed]);
    $cancelled = Order::factory()->create(['status' => OrderStatus::Cancelled]);

    Livewire::test(ListOrders::class)
        ->assertTableActionHidden('cancel', $completed)
        ->assertTableActionHidden('cancel', $cancelled);
});

it('shows order bids in the relation manager', function () {
    $order = Order::factory()->create();
    $bid = OrderBid::factory()->create(['order_id' => $order->id]);

    Livewire::test(BidsRelationManager::class, [
        'ownerRecord' => $order,
        'pageClass' => ViewOrder::class,
    ])
        ->assertOk()
        ->assertCanSeeTableRecords([$bid])
        ->assertSee($bid->specialist->name);
});

it('filters orders by city and status', function () {
    $city = City::factory()->create();
    $matching = Order::factory()->create(['city_id' => $city->id, 'status' => OrderStatus::Published]);
    $otherCity = Order::factory()->create(['status' => OrderStatus::Published]);
    $cancelled = Order::factory()->create(['city_id' => $city->id, 'status' => OrderStatus::Cancelled]);

    Livewire::test(ListOrders::class)
        ->filterTable('city_id', $city->id)
        ->filterTable('status', OrderStatus::Published->value)
        ->assertCanSeeTableRecords([$matching])
        ->assertCanNotSeeTableRecords([$otherCity, $cancelled]);
});
