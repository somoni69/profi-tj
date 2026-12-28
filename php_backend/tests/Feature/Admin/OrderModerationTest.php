<?php

declare(strict_types=1);

use App\Enums\OrderStatus;
use App\Filament\Resources\OrderResource\Pages\ListOrders;
use App\Filament\Resources\OrderResource\Pages\ViewOrder;
use App\Filament\Resources\OrderResource\RelationManagers\BidsRelationManager;
use App\Modules\Auth\Models\User;
use App\Modules\Catalog\Models\City;
use App\Modules\Orders\Models\Order;
use App\Modules\Orders\Models\OrderBid;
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
