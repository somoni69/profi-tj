<?php

declare(strict_types=1);

namespace Tests\Feature\Orders\Support;

use App\Modules\Auth\Models\User;
use App\Modules\Billing\Contracts\WalletServiceInterface;
use App\Modules\Billing\Exceptions\InsufficientBalanceException;
use App\Modules\Billing\Models\Wallet;
use App\Modules\Billing\Models\WalletTransaction;
use App\Modules\Orders\Models\Order;
use App\Modules\Orders\Models\OrderBid;

/**
 * Фейк ledger-сервиса Billing для тестов Orders (реальную реализацию
 * подключает агент C). Записывает вызовы, умеет эмулировать нехватку средств.
 */
class FakeWalletService implements WalletServiceInterface
{
    /** @var array<int, array{method: string, args: array<int, mixed>}> */
    public array $calls = [];

    public bool $insufficient = false;

    public string $bidCharge = '5.00';

    public string $contactOpenCharge = '10.00';

    public function createWallet(User $user): Wallet
    {
        $this->calls[] = ['method' => 'createWallet', 'args' => [$user->id]];

        return Wallet::query()->firstOrCreate(['user_id' => $user->id]);
    }

    public function chargeForBid(User $specialist, Order $order): WalletTransaction
    {
        $this->calls[] = ['method' => 'chargeForBid', 'args' => [$specialist->id, $order->id]];

        if ($this->insufficient) {
            throw new InsufficientBalanceException($this->bidCharge, '0.00');
        }

        return WalletTransaction::factory()->create([
            'user_id' => $specialist->id,
            'type' => 'bid_charge',
            'amount_tjs' => '-'.$this->bidCharge,
            'balance_type' => 'bonus',
            'balance_after_tjs' => '95.00',
            'reference_type' => 'order',
            'reference_id' => $order->id,
            'description' => 'Оплата отклика (fake)',
        ]);
    }

    public function chargeForContactOpen(User $specialist, Order $order, OrderBid $bid): WalletTransaction
    {
        $this->calls[] = ['method' => 'chargeForContactOpen', 'args' => [$specialist->id, $order->id, $bid->id]];

        if ($this->insufficient) {
            throw new InsufficientBalanceException($this->contactOpenCharge, '0.00');
        }

        return WalletTransaction::factory()->create([
            'user_id' => $specialist->id,
            'type' => 'bid_charge',
            'amount_tjs' => '-'.$this->contactOpenCharge,
            'balance_type' => 'real',
            'balance_after_tjs' => '85.00',
            'reference_type' => 'order',
            'reference_id' => $order->id,
            'description' => 'Открытие контакта (fake)',
        ]);
    }

    public function refundBid(OrderBid $bid): WalletTransaction
    {
        $this->calls[] = ['method' => 'refundBid', 'args' => [$bid->id]];

        return WalletTransaction::factory()->create([
            'user_id' => $bid->specialist_id,
            'type' => 'bid_refund',
            'amount_tjs' => $bid->paid_amount_tjs,
            'balance_type' => 'bonus',
            'balance_after_tjs' => '100.00',
            'reference_type' => 'order',
            'reference_id' => $bid->order_id,
            'description' => 'Возврат отклика (fake)',
        ]);
    }

    public function creditTopup(User $user, string $amountTjs, string $referenceId, string $provider): WalletTransaction
    {
        $this->calls[] = ['method' => 'creditTopup', 'args' => [$user->id, $amountTjs]];

        return WalletTransaction::factory()->create([
            'user_id' => $user->id,
            'type' => 'topup',
            'amount_tjs' => $amountTjs,
            'balance_type' => 'real',
            'balance_after_tjs' => $amountTjs,
        ]);
    }

    public function creditWelcomeBonus(User $user): WalletTransaction
    {
        $this->calls[] = ['method' => 'creditWelcomeBonus', 'args' => [$user->id]];

        return WalletTransaction::factory()->create([
            'user_id' => $user->id,
            'type' => 'welcome_bonus',
            'amount_tjs' => '100.00',
            'balance_type' => 'bonus',
            'balance_after_tjs' => '100.00',
        ]);
    }

    public function closeAccount(User $user): void
    {
        $this->calls[] = ['method' => 'closeAccount', 'args' => [$user->id]];
    }

    /**
     * @return array<int, array{method: string, args: array<int, mixed>}>
     */
    public function callsOf(string $method): array
    {
        return array_values(array_filter($this->calls, fn (array $call): bool => $call['method'] === $method));
    }
}