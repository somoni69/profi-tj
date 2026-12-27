<?php

declare(strict_types=1);

use App\Enums\BidStatus;
use App\Enums\WalletTransactionType;
use App\Modules\Auth\Models\User;
use App\Modules\Billing\Contracts\WalletServiceInterface;
use App\Modules\Billing\DTOs\BidCharge;
use App\Modules\Billing\DTOs\ContactOpenCharge;
use App\Modules\Billing\Models\Wallet;
use App\Modules\Billing\Models\WalletTransaction;
use App\Modules\Catalog\Models\Category;
use App\Modules\Orders\Contracts\RefundExpiredBids;
use App\Modules\Orders\Models\Order;
use App\Modules\Orders\Models\OrderBid;
use Illuminate\Support\Str;

/*
| B-H5: возврат отклонённых откликов. Отклик, отклонённый при choose()
| (клиент выбрал другого мастера), на заказе, ушедшем в completed, должен
| вернуть деньги мастеру. Живые published-заказы не трогаем.
*/

beforeEach(function () {
    $this->wallets = app(WalletServiceInterface::class);
    $this->category = Category::factory()->create(['lead_price_tjs' => '5.00']);

    // Платный отклик мастера с реальным списанием в ledger.
    $this->makeChargedBid = function (
        string $bidStatus = 'sent',
        string $orderStatus = 'published',
        int $ageHours = 49,
        bool $contactOpened = false,
    ): OrderBid {
        $specialist = User::factory()->specialist()->create();
        $this->wallets->creditTopup($specialist, '100.00', (string) Str::uuid7(), 'test');

        $order = Order::factory()->create([
            'category_id' => $this->category->id,
            'status' => $orderStatus,
        ]);

        $charge = $this->wallets->chargeForBid(new BidCharge(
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

        if ($contactOpened) {
            $this->wallets->chargeForContactOpen(new ContactOpenCharge(
                specialistId: $specialist->id,
                orderId: $order->id,
                bidId: $bid->id,
                amountTjs: '5.00',
                orderTitle: $order->title,
            ));
        }

        // Состариваем отклик (order_bids — обычная модель, не ledger).
        $bid->created_at = now()->subHours($ageHours);
        $bid->save();

        return $bid;
    };

    $this->refundCount = fn (OrderBid $bid): int => WalletTransaction::query()
        ->where('user_id', $bid->specialist_id)
        ->where('type', WalletTransactionType::BidRefund)
        ->count();
});

it('refunds a rejected bid on a completed order (деньги мастера не сгорают)', function () {
    $bid = ($this->makeChargedBid)('rejected', 'completed', 72);

    $result = app(RefundExpiredBids::class)->run(48);

    expect($bid->fresh()->status)->toBe(BidStatus::Refunded)
        ->and(($this->refundCount)($bid))->toBe(1)
        ->and($result['refunded'])->toBe(1)
        ->and(Wallet::query()->where('user_id', $bid->specialist_id)->first()->balance_tjs)->toBe('100.00');
});

it('does not refund a bid with opened contacts even on a completed order', function () {
    $bid = ($this->makeChargedBid)('rejected', 'completed', 72, contactOpened: true);

    app(RefundExpiredBids::class)->run(48);

    expect($bid->fresh()->status)->toBe(BidStatus::Rejected)
        ->and(($this->refundCount)($bid))->toBe(0)
        ->and(Wallet::query()->where('user_id', $bid->specialist_id)->first()->balance_tjs)->toBe('90.00');
});

it('does not touch bids on a live published order', function () {
    $bid = ($this->makeChargedBid)('rejected', 'published', 72);

    app(RefundExpiredBids::class)->run(48);

    expect($bid->fresh()->status)->toBe(BidStatus::Rejected)
        ->and(($this->refundCount)($bid))->toBe(0)
        ->and(Wallet::query()->where('user_id', $bid->specialist_id)->first()->balance_tjs)->toBe('95.00');
});

it('refunds a rejected bid on an in-progress order exactly once', function () {
    $bid = ($this->makeChargedBid)('rejected', 'in_progress', 72);

    app(RefundExpiredBids::class)->run(48);
    app(RefundExpiredBids::class)->run(48);

    expect($bid->fresh()->status)->toBe(BidStatus::Refunded)
        ->and(($this->refundCount)($bid))->toBe(1)
        ->and(Wallet::query()->where('user_id', $bid->specialist_id)->first()->balance_tjs)->toBe('100.00');
});

it('waits 48 hours before refunding a rejected bid on an in-progress order', function () {
    $bid = ($this->makeChargedBid)('rejected', 'in_progress', 47);

    app(RefundExpiredBids::class)->run(48);

    expect($bid->fresh()->status)->toBe(BidStatus::Rejected)
        ->and(($this->refundCount)($bid))->toBe(0);
});

it('keeps the charge of every other bid on an in-progress order', function (string $status) {
    $bid = ($this->makeChargedBid)($status, 'in_progress', 72);

    app(RefundExpiredBids::class)->run(48);

    expect($bid->fresh()->status->value)->toBe($status)
        ->and(($this->refundCount)($bid))->toBe(0);
})->with(['accepted', 'contacts_exchanged']);

it('keeps refunds of cancelled orders working', function () {
    $bid = ($this->makeChargedBid)('sent', 'cancelled', 72);

    app(RefundExpiredBids::class)->run(48);

    expect($bid->fresh()->status)->toBe(BidStatus::Refunded)
        ->and(($this->refundCount)($bid))->toBe(1);
});
