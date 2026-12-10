<?php

declare(strict_types=1);

use App\Enums\BidStatus;
use App\Enums\WalletTransactionType;
use App\Modules\Auth\Models\User;
use App\Modules\Billing\Contracts\WalletServiceInterface;
use App\Modules\Billing\DTOs\BidCharge;
use App\Modules\Billing\Models\Wallet;
use App\Modules\Billing\Models\WalletTransaction;
use App\Modules\Catalog\Models\Category;
use App\Modules\Orders\Models\Order;
use App\Modules\Orders\Models\OrderBid;
use Illuminate\Console\Scheduling\Schedule;
use Illuminate\Support\Str;

beforeEach(function () {
    $this->service = app(WalletServiceInterface::class);
    $this->category = Category::factory()->create(['lead_price_tjs' => '5.00']);

    // Мастер с пополнением 100 TJS на real, платный отклик, возраст в часах.
    $this->makeChargedBid = function (string $bidStatus = 'sent', int $ageHours = 49, string $orderStatus = 'published'): OrderBid {
        $specialist = User::factory()->specialist()->create();
        $this->service->creditTopup($specialist, '100.00', (string) Str::uuid7(), 'test');

        $order = Order::factory()->create([
            'category_id' => $this->category->id,
            'status' => $orderStatus,
        ]);

        $charge = $this->service->chargeForBid(new BidCharge(
            specialistId: $specialist->id,
            orderId: $order->id,
            amountTjs: '5.00',
            orderTitle: $order->title,
        ));

        $bid = OrderBid::factory()->create([
            'order_id' => $order->id,
            'specialist_id' => $specialist->id,
            'paid_amount_tjs' => '5.00',
            'wallet_transaction_id' => $charge->id,
            'status' => $bidStatus,
        ]);

        // Состариваем отклик (order_bids — обычная модель, не ledger;
        // created_at вне fillable — присваиваем атрибут напрямую).
        $bid->created_at = now()->subHours($ageHours);
        $bid->save();

        return $bid;
    };

    $this->refundCount = fn (OrderBid $bid): int => WalletTransaction::query()
        ->where('user_id', $bid->specialist_id)
        ->where('type', WalletTransactionType::BidRefund)
        ->count();
});

it('does not refund bids on live published orders (C4: заказ старше 48 ч остаётся рабочим)', function () {
    $bid = ($this->makeChargedBid)('sent', 49);

    $this->artisan('billing:refund-expired-bids')->assertSuccessful();

    expect($bid->fresh()->status)->toBe(BidStatus::Sent)
        ->and(($this->refundCount)($bid))->toBe(0)
        ->and(Wallet::query()->where('user_id', $bid->specialist_id)->first()->balance_tjs)->toBe('95.00');
});

it('refunds viewed_by_client bids older than 48 hours on cancelled orders', function () {
    $bid = ($this->makeChargedBid)('viewed_by_client', 50, 'cancelled');

    $this->artisan('billing:refund-expired-bids')->assertSuccessful();

    expect($bid->fresh()->status)->toBe(BidStatus::Refunded);
});

it('refunds rejected bids on cancelled orders (M8: деньги не сгорают)', function () {
    $bid = ($this->makeChargedBid)('rejected', 49, 'cancelled');

    $this->artisan('billing:refund-expired-bids')->assertSuccessful();

    expect($bid->fresh()->status)->toBe(BidStatus::Refunded)
        ->and(($this->refundCount)($bid))->toBe(1);
});

it('does not refund bids younger than 48 hours', function () {
    $bid = ($this->makeChargedBid)('sent', 47);

    $this->artisan('billing:refund-expired-bids')->assertSuccessful();

    expect($bid->fresh()->status)->toBe(BidStatus::Sent)
        ->and(($this->refundCount)($bid))->toBe(0)
        ->and(Wallet::query()->where('user_id', $bid->specialist_id)->first()->balance_tjs)->toBe('95.00');
});

it('does not refund bids with exchanged contacts or accepted bids', function (string $status) {
    $bid = ($this->makeChargedBid)($status, 72);

    $this->artisan('billing:refund-expired-bids')->assertSuccessful();

    expect($bid->fresh()->status->value)->toBe($status)
        ->and(($this->refundCount)($bid))->toBe(0);
})->with(['contacts_exchanged', 'accepted', 'rejected', 'refunded']);

it('does not refund bids on in_progress or completed orders', function (string $orderStatus) {
    $bid = ($this->makeChargedBid)('sent', 72, $orderStatus);

    $this->artisan('billing:refund-expired-bids')->assertSuccessful();

    expect($bid->fresh()->status)->toBe(BidStatus::Sent)
        ->and(($this->refundCount)($bid))->toBe(0);
})->with(['in_progress', 'completed']);

it('refunds bids on cancelled orders', function () {
    $bid = ($this->makeChargedBid)('sent', 49, 'cancelled');

    $this->artisan('billing:refund-expired-bids')->assertSuccessful();

    expect($bid->fresh()->status)->toBe(BidStatus::Refunded)
        ->and(($this->refundCount)($bid))->toBe(1);
});

it('refunds all eligible bids and is safe to run repeatedly', function () {
    $a = ($this->makeChargedBid)('sent', 49, 'cancelled');
    $b = ($this->makeChargedBid)('viewed_by_client', 60, 'cancelled');
    $young = ($this->makeChargedBid)('sent', 10, 'cancelled');
    $exchanged = ($this->makeChargedBid)('contacts_exchanged', 80, 'cancelled');
    $live = ($this->makeChargedBid)('sent', 49);

    $this->artisan('billing:refund-expired-bids')->assertSuccessful();
    $this->artisan('billing:refund-expired-bids')->assertSuccessful();

    expect($a->fresh()->status)->toBe(BidStatus::Refunded)
        ->and($b->fresh()->status)->toBe(BidStatus::Refunded)
        ->and($young->fresh()->status)->toBe(BidStatus::Sent)
        ->and($exchanged->fresh()->status)->toBe(BidStatus::ContactsExchanged)
        ->and($live->fresh()->status)->toBe(BidStatus::Sent)
        ->and(($this->refundCount)($a))->toBe(1)
        ->and(($this->refundCount)($b))->toBe(1)
        ->and(WalletTransaction::query()->where('type', WalletTransactionType::BidRefund)->count())->toBe(2);
});

it('registers the refund command on an hourly schedule', function () {
    $schedule = app(Schedule::class);

    $events = collect($schedule->events())
        ->filter(fn ($event) => str_contains((string) $event->command, 'billing:refund-expired-bids'));

    expect($events)->toHaveCount(1)
        ->and($events->first()->expression)->toBe('0 * * * *');
});
