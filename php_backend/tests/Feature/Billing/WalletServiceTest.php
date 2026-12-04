<?php

declare(strict_types=1);

use App\Enums\BalanceType;
use App\Enums\BidStatus;
use App\Enums\WalletTransactionType;
use App\Modules\Auth\Models\User;
use App\Modules\Billing\Contracts\WalletServiceInterface;
use App\Modules\Billing\DTOs\BidCharge;
use App\Modules\Billing\DTOs\BidRefund;
use App\Modules\Billing\DTOs\ContactOpenCharge;
use App\Modules\Billing\Exceptions\InsufficientBalanceException;
use App\Modules\Billing\Exceptions\RefundNotAllowedException;
use App\Modules\Billing\Models\Wallet;
use App\Modules\Billing\Models\WalletTransaction;
use App\Modules\Catalog\Models\Category;
use App\Modules\Orders\Models\Order;
use App\Modules\Orders\Models\OrderBid;
use Illuminate\Support\Str;

beforeEach(function () {
    $this->service = app(WalletServiceInterface::class);

    $this->specialist = User::factory()->specialist()->create();
    $this->category = Category::factory()->create([
        'lead_price_tjs' => '5.00',
        'contact_open_price_tjs' => '10.00',
    ]);
    $this->order = Order::factory()->create(['category_id' => $this->category->id]);

    $this->makeWallet = fn (string $real, string $bonus): Wallet => Wallet::factory()->create([
        'user_id' => $this->specialist->id,
        'balance_tjs' => $real,
        'bonus_balance_tjs' => $bonus,
    ]);

    $this->makeBid = fn (WalletTransaction $charge, string $status = 'sent'): OrderBid => OrderBid::factory()->create([
        'order_id' => $this->order->id,
        'specialist_id' => $this->specialist->id,
        'paid_amount_tjs' => '5.00',
        'wallet_transaction_id' => $charge->id,
        'status' => $status,
    ]);
});

it('creates a wallet idempotently', function () {
    $first = $this->service->createWallet($this->specialist);
    $second = $this->service->createWallet($this->specialist);

    expect($second->user_id)->toBe($first->user_id)
        ->and($first->balance_tjs)->toBe('0.00')
        ->and($first->bonus_balance_tjs)->toBe('0.00')
        ->and(Wallet::query()->where('user_id', $this->specialist->id)->count())->toBe(1);
});

it('does not allow mass-assigning balances (L1)', function () {
    $wallet = Wallet::query()->create([
        'user_id' => $this->specialist->id,
        'balance_tjs' => '999.00',
        'bonus_balance_tjs' => '999.00',
    ]);

    expect($wallet->fresh()->balance_tjs)->toBe('0.00')
        ->and($wallet->fresh()->bonus_balance_tjs)->toBe('0.00');
});

it('charges a bid from bonus balance first (single ledger row)', function () {
    ($this->makeWallet)('0.00', '100.00');

    $tx = $this->service->chargeForBid(walletBidCharge());

    expect($tx->type)->toBe(WalletTransactionType::BidCharge)
        ->and($tx->amount_tjs)->toBe('-5.00')
        ->and($tx->balance_type)->toBe(BalanceType::Bonus)
        ->and($tx->balance_after_tjs)->toBe('95.00')
        ->and($tx->reference_type)->toBe('order_bid')
        ->and($tx->reference_id)->toBe($this->order->id)
        ->and($tx->created_at)->not->toBeNull();

    $wallet = Wallet::query()->where('user_id', $this->specialist->id)->first();
    expect($wallet->bonus_balance_tjs)->toBe('95.00')
        ->and($wallet->balance_tjs)->toBe('0.00')
        ->and(WalletTransaction::query()->where('user_id', $this->specialist->id)->count())->toBe(1);
});

it('splits a mixed charge into TWO ledger rows with correct balance_after', function () {
    ($this->makeWallet)('10.00', '3.00');

    $tx = $this->service->chargeForBid(walletBidCharge());

    $rows = WalletTransaction::query()
        ->where('user_id', $this->specialist->id)
        ->orderBy('created_at')->orderBy('id')
        ->get();

    expect($rows)->toHaveCount(2);

    $bonusRow = $rows->firstWhere('balance_type', BalanceType::Bonus);
    $realRow = $rows->firstWhere('balance_type', BalanceType::Real);

    expect($bonusRow->amount_tjs)->toBe('-3.00')
        ->and($bonusRow->balance_after_tjs)->toBe('0.00')
        ->and($realRow->amount_tjs)->toBe('-2.00')
        ->and($realRow->balance_after_tjs)->toBe('8.00')
        ->and($tx->id)->toBe($realRow->id); // возвращается последняя (real) строка

    $wallet = Wallet::query()->where('user_id', $this->specialist->id)->first();
    expect($wallet->balance_tjs)->toBe('8.00')
        ->and($wallet->bonus_balance_tjs)->toBe('0.00');
});

it('charges from real balance when bonus is empty', function () {
    ($this->makeWallet)('10.00', '0.00');

    $tx = $this->service->chargeForBid(walletBidCharge());

    expect($tx->balance_type)->toBe(BalanceType::Real)
        ->and($tx->amount_tjs)->toBe('-5.00')
        ->and($tx->balance_after_tjs)->toBe('5.00')
        ->and(WalletTransaction::query()->where('user_id', $this->specialist->id)->count())->toBe(1);
});

it('drains bonus to exactly zero when price equals bonus', function () {
    ($this->makeWallet)('7.00', '5.00');

    $tx = $this->service->chargeForBid(walletBidCharge());

    expect($tx->balance_type)->toBe(BalanceType::Bonus)
        ->and($tx->balance_after_tjs)->toBe('0.00');

    $wallet = Wallet::query()->where('user_id', $this->specialist->id)->first();
    expect($wallet->bonus_balance_tjs)->toBe('0.00')
        ->and($wallet->balance_tjs)->toBe('7.00');
});

it('throws InsufficientBalanceException without touching balances or ledger', function () {
    ($this->makeWallet)('1.00', '1.00');

    try {
        $this->service->chargeForBid(walletBidCharge());
        $this->fail('Expected InsufficientBalanceException was not thrown.');
    } catch (InsufficientBalanceException $e) {
        expect($e->requiredTjs)->toBe('5.00')
            ->and($e->availableTjs)->toBe('2.00');
    }

    $wallet = Wallet::query()->where('user_id', $this->specialist->id)->first();
    expect($wallet->balance_tjs)->toBe('1.00')
        ->and($wallet->bonus_balance_tjs)->toBe('1.00')
        ->and(WalletTransaction::query()->where('user_id', $this->specialist->id)->count())->toBe(0);
});

it('refunds a bonus charge back to bonus without changing the bid', function () {
    ($this->makeWallet)('0.00', '100.00');
    $charge = $this->service->chargeForBid(walletBidCharge());
    $bid = ($this->makeBid)($charge);

    $refund = $this->service->refundBid(walletBidRefund($bid));

    expect($refund->type)->toBe(WalletTransactionType::BidRefund)
        ->and($refund->amount_tjs)->toBe('5.00')
        ->and($refund->balance_type)->toBe(BalanceType::Bonus)
        ->and($refund->balance_after_tjs)->toBe('100.00')
        ->and($refund->reference_type)->toBe('order_bid')
        ->and($refund->reference_id)->toBe($bid->id)
        ->and($bid->fresh()->status)->toBe(BidStatus::Sent);

    $wallet = Wallet::query()->where('user_id', $this->specialist->id)->first();
    expect($wallet->bonus_balance_tjs)->toBe('100.00')
        ->and($wallet->balance_tjs)->toBe('0.00');
});

it('refunds a mixed charge to BOTH balance types', function () {
    ($this->makeWallet)('10.00', '3.00');
    $charge = $this->service->chargeForBid(walletBidCharge());
    $bid = ($this->makeBid)($charge);

    $this->service->refundBid(walletBidRefund($bid));

    $refunds = WalletTransaction::query()
        ->where('user_id', $this->specialist->id)
        ->where('type', WalletTransactionType::BidRefund)
        ->get();

    expect($refunds)->toHaveCount(2)
        ->and($refunds->firstWhere('balance_type', BalanceType::Bonus)->amount_tjs)->toBe('3.00')
        ->and($refunds->firstWhere('balance_type', BalanceType::Real)->amount_tjs)->toBe('2.00');

    $wallet = Wallet::query()->where('user_id', $this->specialist->id)->first();
    expect($wallet->balance_tjs)->toBe('10.00')
        ->and($wallet->bonus_balance_tjs)->toBe('3.00');
});

it('refundBid is idempotent (no second refund, same transaction returned)', function () {
    ($this->makeWallet)('0.00', '100.00');
    $charge = $this->service->chargeForBid(walletBidCharge());
    $bid = ($this->makeBid)($charge);

    $first = $this->service->refundBid(walletBidRefund($bid));
    $second = $this->service->refundBid(walletBidRefund($bid->fresh()));

    expect($second->id)->toBe($first->id)
        ->and(WalletTransaction::query()
            ->where('user_id', $this->specialist->id)
            ->where('type', WalletTransactionType::BidRefund)->count())->toBe(1);

    $wallet = Wallet::query()->where('user_id', $this->specialist->id)->first();
    expect($wallet->bonus_balance_tjs)->toBe('100.00');
});

it('does not refund into a closed account (balance stays zero)', function () {
    ($this->makeWallet)('10.00', '3.00');
    $charge = $this->service->chargeForBid(walletBidCharge());
    $bid = ($this->makeBid)($charge);

    $this->service->closeAccount($this->specialist);

    // Крон возврата не должен «воскрешать» баланс удалённого аккаунта.
    expect(fn () => $this->service->refundBid(walletBidRefund($bid)))
        ->toThrow(RefundNotAllowedException::class);

    $wallet = Wallet::query()->where('user_id', $this->specialist->id)->first();
    expect($wallet->balance_tjs)->toBe('0.00')
        ->and($wallet->bonus_balance_tjs)->toBe('0.00');
});

it('ignores a fallback charge belonging to another specialist', function () {
    ($this->makeWallet)('0.00', '0.00');

    $other = User::factory()->specialist()->create();
    Wallet::factory()->create([
        'user_id' => $other->id,
        'balance_tjs' => '0.00',
        'bonus_balance_tjs' => '100.00',
    ]);
    $foreignCharge = $this->service->chargeForBid(new BidCharge(
        specialistId: $other->id,
        orderId: $this->order->id,
        amountTjs: '5.00',
        orderTitle: $this->order->title,
    ));

    $bid = OrderBid::factory()->create([
        'order_id' => $this->order->id,
        'specialist_id' => $this->specialist->id,
        'paid_amount_tjs' => '5.00',
        'wallet_transaction_id' => $foreignCharge->id,
        'status' => 'sent',
    ]);

    expect(fn () => $this->service->refundBid(walletBidRefund($bid)))
        ->toThrow(RuntimeException::class);

    $wallet = Wallet::query()->where('user_id', $this->specialist->id)->first();
    expect($wallet->balance_tjs)->toBe('0.00')
        ->and($wallet->bonus_balance_tjs)->toBe('0.00');
});

it('credits a topup to real balance idempotently by referenceId', function () {
    $this->service->createWallet($this->specialist);
    $reference = (string) Str::uuid7();

    $first = $this->service->creditTopup($this->specialist, '50.00', $reference, 'smartpay');
    $second = $this->service->creditTopup($this->specialist, '50.00', $reference, 'smartpay');

    expect($first->type)->toBe(WalletTransactionType::Topup)
        ->and($first->amount_tjs)->toBe('50.00')
        ->and($first->balance_type)->toBe(BalanceType::Real)
        ->and($first->balance_after_tjs)->toBe('50.00')
        ->and($first->reference_type)->toBe('payment_invoice')
        ->and($first->reference_id)->toBe($reference)
        ->and($second->id)->toBe($first->id);

    $wallet = Wallet::query()->where('user_id', $this->specialist->id)->first();
    expect($wallet->balance_tjs)->toBe('50.00')
        ->and($wallet->bonus_balance_tjs)->toBe('0.00')
        ->and(WalletTransaction::query()->where('user_id', $this->specialist->id)->count())->toBe(1);

    // Другой referenceId — новое зачисление.
    $this->service->creditTopup($this->specialist, '10.00', (string) Str::uuid7(), 'alif');
    expect(Wallet::query()->where('user_id', $this->specialist->id)->first()->balance_tjs)->toBe('60.00');
});

it('charges for a bid idempotently under the wallet lock (H2)', function () {
    ($this->makeWallet)('0.00', '100.00');

    $first = $this->service->chargeForBid(walletBidCharge());
    $second = $this->service->chargeForBid(walletBidCharge());

    expect($second->id)->toBe($first->id)
        ->and(WalletTransaction::query()
            ->where('user_id', $this->specialist->id)
            ->where('type', WalletTransactionType::BidCharge)->count())->toBe(1)
        ->and(Wallet::query()->where('user_id', $this->specialist->id)->first()->bonus_balance_tjs)->toBe('95.00');
});

it('charges contact open price idempotently per (specialist, order)', function () {
    ($this->makeWallet)('0.00', '100.00');
    $charge = $this->service->chargeForBid(walletBidCharge());
    $bid = ($this->makeBid)($charge);

    $first = $this->service->chargeForContactOpen(walletContactCharge($bid));
    $second = $this->service->chargeForContactOpen(walletContactCharge($bid));

    expect($first->type)->toBe(WalletTransactionType::BidCharge)
        ->and($first->amount_tjs)->toBe('-10.00')
        ->and($first->balance_type)->toBe(BalanceType::Bonus)
        ->and($first->reference_type)->toBe('contact_open')
        ->and($first->reference_id)->toBe($bid->id)
        ->and($first->description)->toContain('контакта')
        ->and($second->id)->toBe($first->id);

    $wallet = Wallet::query()->where('user_id', $this->specialist->id)->first();
    expect($wallet->bonus_balance_tjs)->toBe('85.00') // 100 - 5 (bid) - 10 (contact)
        ->and(WalletTransaction::query()
            ->where('user_id', $this->specialist->id)
            ->where('reference_type', 'contact_open')->count())->toBe(1);
});

it('throws on contact open when funds are insufficient', function () {
    ($this->makeWallet)('0.00', '5.00');
    $charge = $this->service->chargeForBid(walletBidCharge()); // bonus 5 → 0
    $bid = ($this->makeBid)($charge);

    try {
        $this->service->chargeForContactOpen(walletContactCharge($bid));
        $this->fail('Expected InsufficientBalanceException was not thrown.');
    } catch (InsufficientBalanceException $e) {
        expect($e->requiredTjs)->toBe('10.00');
    }

    $wallet = Wallet::query()->where('user_id', $this->specialist->id)->first();
    expect($wallet->bonus_balance_tjs)->toBe('0.00')
        ->and($wallet->balance_tjs)->toBe('0.00');
});

it('keeps ledger rows created by the service immutable', function () {
    ($this->makeWallet)('10.00', '0.00');
    $tx = $this->service->chargeForBid(walletBidCharge());

    $tx->update(['amount_tjs' => '-1.00']);
})->throws(RuntimeException::class, 'immutable ledger');

it('auto-creates a missing wallet on first movement', function () {
    expect(Wallet::query()->where('user_id', $this->specialist->id)->exists())->toBeFalse();

    $this->service->creditTopup($this->specialist, '10.00', (string) Str::uuid7(), 'test');

    $wallet = Wallet::query()->where('user_id', $this->specialist->id)->first();
    expect($wallet)->not->toBeNull()
        ->and($wallet->balance_tjs)->toBe('10.00')
        ->and($wallet->bonus_balance_tjs)->toBe('0.00');
});

it('refuses to refund a bid after contacts were opened', function () {
    ($this->makeWallet)('0.00', '100.00');
    $charge = $this->service->chargeForBid(walletBidCharge());
    $bid = ($this->makeBid)($charge);
    $this->service->chargeForContactOpen(walletContactCharge($bid));

    // choose() раньше переписывал contacts_exchanged в rejected, и cancel возвращал лид.
    $bid->forceFill(['status' => BidStatus::Rejected])->save();

    expect(fn () => $this->service->refundBid(walletBidRefund($bid->fresh())))
        ->toThrow(RefundNotAllowedException::class);

    $wallet = Wallet::query()->where('user_id', $this->specialist->id)->first();
    expect($wallet->bonus_balance_tjs)->toBe('85.00')
        ->and($bid->fresh()->status)->toBe(BidStatus::Rejected)
        ->and(WalletTransaction::query()
            ->where('user_id', $this->specialist->id)
            ->where('type', WalletTransactionType::BidRefund)
            ->count())->toBe(0);
});

it('refuses to refund an accepted bid', function () {
    ($this->makeWallet)('0.00', '100.00');
    $charge = $this->service->chargeForBid(walletBidCharge());
    $bid = ($this->makeBid)($charge, 'accepted');

    expect(fn () => $this->service->refundBid(walletBidRefund($bid)))
        ->toThrow(RefundNotAllowedException::class);

    expect(Wallet::query()->where('user_id', $this->specialist->id)->first()->bonus_balance_tjs)->toBe('95.00');
});

function walletBidCharge(): BidCharge
{
    $order = test()->order;

    return new BidCharge(
        specialistId: test()->specialist->id,
        orderId: $order->id,
        amountTjs: '5.00',
        orderTitle: $order->title,
    );
}

function walletContactCharge(OrderBid $bid): ContactOpenCharge
{
    $order = test()->order;

    return new ContactOpenCharge(
        specialistId: $bid->specialist_id,
        orderId: $order->id,
        bidId: $bid->id,
        amountTjs: '10.00',
        orderTitle: $order->title,
    );
}

function walletBidRefund(OrderBid $bid): BidRefund
{
    return new BidRefund(
        bidId: $bid->id,
        specialistId: $bid->specialist_id,
        orderId: $bid->order_id,
        status: $bid->status,
        walletTransactionId: $bid->wallet_transaction_id,
    );
}
