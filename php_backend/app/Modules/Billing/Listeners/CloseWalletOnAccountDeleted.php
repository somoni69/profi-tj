<?php

declare(strict_types=1);

namespace App\Modules\Billing\Listeners;

use App\Modules\Auth\Events\AccountDeleted;
use App\Modules\Billing\Contracts\WalletServiceInterface;

/**
 * Закрытие кошелька удалённого аккаунта: остаток обоих балансов
 * списывается строками ledger account_closure (баланс не хранится
 * на удалённом аккаунте).
 */
class CloseWalletOnAccountDeleted
{
    public function __construct(private readonly WalletServiceInterface $wallets) {}

    public function handle(AccountDeleted $event): void
    {
        $this->wallets->closeAccount($event->user);
    }
}
