<?php

declare(strict_types=1);

namespace Tests\Feature\Orders\Support;

use App\Modules\Auth\Models\User;
use App\Modules\Billing\Contracts\WalletServiceInterface;
use App\Modules\Billing\DTOs\BidCharge;
use App\Modules\Billing\DTOs\BidRefund;
use App\Modules\Billing\DTOs\ContactOpenCharge;
use App\Modules\Billing\Exceptions\InsufficientBalanceException;
use App\Modules\Billing\Models\Wallet;
use App\Modules\Billing\Models\WalletTransaction;

/**
 * Фейк ledger-сервиса Billing для тестов Orders.
 * Записывает вызовы, умеет эмулировать нехватку средств.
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

    public function chargeForBid(BidCharge $charge): WalletTransaction
    {
        $this->calls[] = ['method' => 'chargeForBid', 'args' => [$charge->specialistId, $charge->orderId]];

        if ($this->insufficient) {
            throw new InsufficientBalanceException($this->bidCharge, '0.00');
        }

        return WalletTransaction::factory()->create([
            'user_id' => $charge->specialistId,
            'type' => 'bid_charge',
            'amount_tjs' => '-'.$this->bidCharge,
            'balance_type' => 'bonus',
            'balance_after_tjs' => '95.00',
            'reference_type' => 'order',
            'reference_id' => $charge->orderId,
            'description' => 'Оплата отклика (fake)',
        ]);
    }

    public function chargeForContactOpen(ContactOpenCharge $charge): WalletTransaction
    {
        $this->calls[] = ['method' => 'chargeForContactOpen', 'args' => [$charge->specialistId, $charge->orderId, $charge->bidId]];

        if ($this->insufficient) {
            throw new InsufficientBalanceException($this->contactOpenCharge, '0.00');
        }

        return WalletTransaction::factory()->create([
            'user_id' => $charge->specialistId,
            'type' => 'bid_charge',
            'amount_tjs' => '-'.$this->contactOpenCharge,
            'balance_type' => 'real',
            'balance_after_tjs' => '85.00',
            'reference_type' => 'order',
            'reference_id' => $charge->orderId,
            'description' => 'Открытие контакта (fake)',
        ]);
    }

    public function refundBid(BidRefund $refund): WalletTransaction
    {
        $this->calls[] = ['method' => 'refundBid', 'args' => [$refund->bidId]];

        return WalletTransaction::factory()->create([
            'user_id' => $refund->specialistId,
            'type' => 'bid_refund',
            'amount_tjs' => '5.00',
            'balance_type' => 'bonus',
            'balance_after_tjs' => '100.00',
            'reference_type' => 'order',
            'reference_id' => $refund->orderId,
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
