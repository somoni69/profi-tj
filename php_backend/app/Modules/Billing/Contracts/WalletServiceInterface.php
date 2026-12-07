<?php

declare(strict_types=1);

namespace App\Modules\Billing\Contracts;

use App\Modules\Auth\Models\User;
use App\Modules\Billing\DTOs\BidCharge;
use App\Modules\Billing\DTOs\BidRefund;
use App\Modules\Billing\DTOs\ContactOpenCharge;
use App\Modules\Billing\Models\Wallet;
use App\Modules\Billing\Models\WalletTransaction;

/**
 * Контракт ledger-сервиса кошелька (реализует wave-2, модуль Billing).
 *
 * Инварианты реализации:
 * - любое движение средств — новая строка wallet_transactions внутри
 *   DB::transaction() с Wallet::lockForUpdate();
 * - бонусный баланс, если на нём уже есть средства, списывается первым;
 * - приветственный бонус не начисляется: такого метода в контракте нет;
 * - при нехватке средств — InsufficientBalanceException (HTTP 402);
 * - UPDATE/DELETE wallet_transactions запрещены.
 */
interface WalletServiceInterface
{
    /**
     * Создать пустой кошелёк пользователю при регистрации (идемпотентно).
     */
    public function createWallet(User $user): Wallet;

    /**
     * Списать стоимость отклика. Цена приходит в DTO.
     * Бросает InsufficientBalanceException при нехватке средств.
     */
    public function chargeForBid(BidCharge $charge): WalletTransaction;

    /**
     * Списать стоимость открытия контакта. Идемпотентно по id отклика.
     * Бросает InsufficientBalanceException при нехватке средств.
     */
    public function chargeForContactOpen(ContactOpenCharge $charge): WalletTransaction;

    /**
     * Вернуть оплату отклика. Идемпотентно по строке ledger.
     * Статус отклика не меняет — это делает Orders.
     * RefundNotAllowedException — контакты уже открыты или мастер выбран.
     */
    public function refundBid(BidRefund $refund): WalletTransaction;

    /**
     * Зачислить пополнение через эквайринг на real-баланс (идемпотентно по referenceId).
     */
    public function creditTopup(User $user, string $amountTjs, string $referenceId, string $provider): WalletTransaction;

    /**
     * Списать остаток обоих балансов при удалении аккаунта (строки ledger
     * account_closure) и ВСЕГДА записать маркер закрытия кошелька
     * (account_closure, balance_type=real) — в том числе при нулевом
     * остатке: по нему refundBid() запрещает возврат на закрытый кошелёк.
     * Идемпотентно: повторный вызов не создаёт вторую строку.
     */
    public function closeAccount(User $user): void;
}
