<?php

declare(strict_types=1);

namespace App\Modules\Billing\Console;

use App\Enums\BalanceType;
use App\Modules\Billing\Models\Wallet;
use App\Modules\Billing\Models\WalletTransaction;
use App\Modules\Billing\Support\Money;
use Illuminate\Console\Command;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Support\Facades\Log;

/**
 * Сверка кошельков с ledger: баланс обязан равняться сумме своих строк.
 *
 * Ничего не исправляет: ledger неизменяем, а расхождение значит, что баланс
 * поменяли в обход WalletService. Разбирать его должен человек.
 */
class AuditWalletsCommand extends Command
{
    protected $signature = 'billing:audit-wallets';

    protected $description = 'Сверить балансы кошельков с суммой строк ledger';

    public function handle(): int
    {
        $checked = 0;
        $mismatched = 0;

        // Баланс и суммы — одним запросом: между двумя отдельными могла бы
        // пройти оплата, и сверка подняла бы ложную тревогу.
        Wallet::query()
            ->select('wallets.*')
            ->selectSub($this->ledgerSum(BalanceType::Real), 'ledger_real')
            ->selectSub($this->ledgerSum(BalanceType::Bonus), 'ledger_bonus')
            ->chunkById(500, function ($wallets) use (&$checked, &$mismatched): void {
                foreach ($wallets as $wallet) {
                    $checked++;

                    if (Money::equals($wallet->balance_tjs, $wallet->ledger_real ?? 0)
                        && Money::equals($wallet->bonus_balance_tjs, $wallet->ledger_bonus ?? 0)) {
                        continue;
                    }

                    $mismatched++;

                    Log::critical('wallet.ledger_mismatch', [
                        'user_id' => $wallet->user_id,
                        'balance' => $wallet->balance_tjs,
                        'ledger' => Money::format(Money::toCents($wallet->ledger_real ?? 0)),
                        'bonus_balance' => $wallet->bonus_balance_tjs,
                        'bonus_ledger' => Money::format(Money::toCents($wallet->ledger_bonus ?? 0)),
                    ]);
                }
            }, 'user_id');

        $this->info("Сверка кошельков: проверено {$checked}, расхождений {$mismatched}.");

        return $mismatched === 0 ? self::SUCCESS : self::FAILURE;
    }

    /**
     * @return Builder<WalletTransaction>
     */
    private function ledgerSum(BalanceType $type): Builder
    {
        return WalletTransaction::query()
            ->selectRaw('SUM(amount_tjs)')
            ->whereColumn('wallet_transactions.user_id', 'wallets.user_id')
            ->where('balance_type', $type);
    }
}
