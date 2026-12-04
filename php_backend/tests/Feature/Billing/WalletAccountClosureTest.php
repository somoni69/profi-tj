<?php

declare(strict_types=1);

use App\Enums\BalanceType;
use App\Enums\BidStatus;
use App\Enums\WalletTransactionType;
use App\Modules\Auth\Models\User;
use App\Modules\Billing\Contracts\WalletServiceInterface;
use App\Modules\Billing\DTOs\BidCharge;
use App\Modules\Billing\DTOs\BidRefund;
use App\Modules\Billing\Exceptions\RefundNotAllowedException;
use App\Modules\Billing\Models\Wallet;
use App\Modules\Billing\Models\WalletTransaction;
use App\Modules\Catalog\Models\Category;
use App\Modules\Orders\Models\Order;
use App\Modules\Orders\Models\OrderBid;

/*
| B-M4 (аудит): маркер закрытия кошелька.
|
| closeAccount() при нулевом остатке НЕ писал строку account_closure,
| поэтому refundBid() (проверка exists() по account_closure) мог начислить
| возврат на кошелёк уже удалённого аккаунта. Теперь маркер пишется всегда.
*/

beforeEach(function (): void {
    $this->service = app(WalletServiceInterface::class);

    $this->specialist = User::factory()->specialist()->create();
    $this->category = Category::factory()->create([
        'lead_price_tjs' => '5.00',
        'contact_open_price_tjs' => '10.00',
    ]);
    $this->order = Order::factory()->create(['category_id' => $this->category->id]);
});

it('writes an account_closure marker even when the balance is zero', function (): void {
    Wallet::factory()->create([
        'user_id' => $this->specialist->id,
        'balance_tjs' => '0.00',
        'bonus_balance_tjs' => '0.00',
    ]);

    $this->service->closeAccount($this->specialist);

    $closure = WalletTransaction::query()
        ->where('user_id', $this->specialist->id)
        ->where('type', WalletTransactionType::AccountClosure)
        ->get();

    expect($closure)->toHaveCount(1);

    $marker = $closure->first();
    expect($marker->amount_tjs)->toBe('0.00')
        ->and($marker->balance_type)->toBe(BalanceType::Real)
        ->and($marker->balance_after_tjs)->toBe('0.00')
        ->and($marker->reference_type)->toBe('account')
        ->and($marker->reference_id)->toBe($this->specialist->id);

    // Балансы не тронуты: маркер — не движение денег.
    $wallet = Wallet::query()->where('user_id', $this->specialist->id)->first();
    expect($wallet->balance_tjs)->toBe('0.00')
        ->and($wallet->bonus_balance_tjs)->toBe('0.00');
});

it('does not refund a bid into a wallet closed with a zero balance', function (): void {
    // Бонуса ровно на один отклик: после списания остаток = 0.00.
    Wallet::factory()->create([
        'user_id' => $this->specialist->id,
        'balance_tjs' => '0.00',
        'bonus_balance_tjs' => '5.00',
    ]);

    $charge = $this->service->chargeForBid(new BidCharge(
        specialistId: $this->specialist->id,
        orderId: $this->order->id,
        amountTjs: '5.00',
        orderTitle: $this->order->title,
    ));

    $bid = OrderBid::factory()->create([
        'order_id' => $this->order->id,
        'specialist_id' => $this->specialist->id,
        'paid_amount_tjs' => '5.00',
        'wallet_transaction_id' => $charge->id,
        'status' => 'sent',
    ]);

    $this->service->closeAccount($this->specialist);

    // Крон возврата не должен «воскресить» баланс удалённого аккаунта.
    expect(fn () => $this->service->refundBid(new BidRefund(
        bidId: $bid->id,
        specialistId: $this->specialist->id,
        orderId: $this->order->id,
        status: BidStatus::Sent,
        walletTransactionId: $bid->wallet_transaction_id,
    )))->toThrow(RefundNotAllowedException::class);

    expect(WalletTransaction::query()
        ->where('user_id', $this->specialist->id)
        ->where('type', WalletTransactionType::BidRefund)
        ->count())->toBe(0);

    $wallet = Wallet::query()->where('user_id', $this->specialist->id)->first();
    expect($wallet->balance_tjs)->toBe('0.00')
        ->and($wallet->bonus_balance_tjs)->toBe('0.00');
});

it('is idempotent: a repeated closeAccount does not create a second marker', function (): void {
    Wallet::factory()->create([
        'user_id' => $this->specialist->id,
        'balance_tjs' => '0.00',
        'bonus_balance_tjs' => '0.00',
    ]);

    $this->service->closeAccount($this->specialist);
    $this->service->closeAccount($this->specialist);
    $this->service->closeAccount($this->specialist);

    expect(WalletTransaction::query()
        ->where('user_id', $this->specialist->id)
        ->where('type', WalletTransactionType::AccountClosure)
        ->count())->toBe(1);
});

it('keeps a single real marker when the bonus balance is closed', function (): void {
    Wallet::factory()->create([
        'user_id' => $this->specialist->id,
        'balance_tjs' => '0.00',
        'bonus_balance_tjs' => '100.00',
    ]);

    $this->service->closeAccount($this->specialist);

    $closure = WalletTransaction::query()
        ->where('user_id', $this->specialist->id)
        ->where('type', WalletTransactionType::AccountClosure)
        ->orderBy('created_at')
        ->orderBy('id')
        ->get();

    // bonus списан первой строкой, маркер на real — второй.
    expect($closure)->toHaveCount(2)
        ->and($closure->first()->balance_type)->toBe(BalanceType::Bonus)
        ->and($closure->first()->amount_tjs)->toBe('-100.00')
        ->and($closure->last()->balance_type)->toBe(BalanceType::Real)
        ->and($closure->last()->amount_tjs)->toBe('0.00');

    $wallet = Wallet::query()->where('user_id', $this->specialist->id)->first();
    expect($wallet->balance_tjs)->toBe('0.00')
        ->and($wallet->bonus_balance_tjs)->toBe('0.00');
});
