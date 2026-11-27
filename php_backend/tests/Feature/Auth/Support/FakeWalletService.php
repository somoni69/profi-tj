<?php

declare(strict_types=1);

namespace Tests\Feature\Auth\Support;

use App\Modules\Auth\Models\User;
use App\Modules\Billing\Contracts\WalletServiceInterface;
use App\Modules\Billing\Models\Wallet;
use App\Modules\Billing\Models\WalletTransaction;
use App\Modules\Orders\Models\Order;
use App\Modules\Orders\Models\OrderBid;
use LogicException;

/**
 * Фейк WalletServiceInterface для тестов Auth (реализация — агент C).
 * Трекает вызовы createWallet / creditWelcomeBonus; остальные методы
 * не ожидаются в Auth-флоу и падают явно.
 */
class FakeWalletService implements WalletServiceInterface
{
    /** @var list<string> user id */
    public array $createdWallets = [];

    /** @var list<string> user id */
    public array $welcomeBonuses = [];

    /** @var list<string> user id */
    public array $closedAccounts = [];

    public static function bind(): self
    {
        $fake = new self();
        app()->instance(WalletServiceInterface::class, $fake);

        return $fake;
    }

    public function createWallet(User $user): Wallet
    {
        $this->createdWallets[] = $user->id;

        return new Wallet();
    }

    public function creditWelcomeBonus(User $user): WalletTransaction
    {
        $this->welcomeBonuses[] = $user->id;

        return new WalletTransaction();
    }

    public function chargeForBid(User $specialist, Order $order): WalletTransaction
    {
        throw new LogicException('chargeForBid не ожидается в тестах Auth.');
    }

    public function chargeForContactOpen(User $specialist, Order $order, OrderBid $bid): WalletTransaction
    {
        throw new LogicException('chargeForContactOpen не ожидается в тестах Auth.');
    }

    public function refundBid(OrderBid $bid): WalletTransaction
    {
        throw new LogicException('refundBid не ожидается в тестах Auth.');
    }

    public function creditTopup(User $user, string $amountTjs, string $referenceId, string $provider): WalletTransaction
    {
        throw new LogicException('creditTopup не ожидается в тестах Auth.');
    }

    public function closeAccount(User $user): void
    {
        $this->closedAccounts[] = $user->id;
    }
}