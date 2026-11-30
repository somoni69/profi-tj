<?php

declare(strict_types=1);

namespace App\Modules\Billing\Contracts;

use App\Modules\Auth\Models\User;
use App\Modules\Billing\Models\Wallet;
use App\Modules\Billing\Models\WalletTransaction;
use App\Modules\Orders\Models\Order;
use App\Modules\Orders\Models\OrderBid;

/**
 * Контракт ledger-сервиса кошелька (реализует wave-2, модуль Billing).
 *
 * Инварианты реализации:
 * - любое движение средств — новая строка wallet_transactions внутри
 *   DB::transaction() с Wallet::lockForUpdate();
 * - бонусный баланс списывается первым;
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
     * Списать стоимость отклика (lead_price категории) с кошелька мастера.
     * Бросает InsufficientBalanceException при нехватке средств.
     */
    public function chargeForBid(User $specialist, Order $order): WalletTransaction;

    /**
     * Списать стоимость прямого открытия контакта (contact_open_price категории).
     * Идемпотентно в рамках пары (specialist, order): повтор не списывает дважды.
     * Бросает InsufficientBalanceException при нехватке средств.
     */
    public function chargeForContactOpen(User $specialist, Order $order, OrderBid $bid): WalletTransaction;

    /**
     * Вернуть оплату отклика (контакты не открыты в течение 48 ч / отмена заказа).
     * Идемпотентно: повторный вызов не должен создавать второй возврат.
     * RefundNotAllowedException — контакты уже открыты или мастер выбран.
     */
    public function refundBid(OrderBid $bid): WalletTransaction;

    /**
     * Зачислить пополнение через эквайринг на real-баланс (идемпотентно по referenceId).
     */
    public function creditTopup(User $user, string $amountTjs, string $referenceId, string $provider): WalletTransaction;

    /**
     * Начислить welcome-бонус 100.00 TJS на bonus-баланс при активации мастера (один раз).
     */
    public function creditWelcomeBonus(User $user): WalletTransaction;

    /**
     * Списать остаток обоих балансов при удалении аккаунта (строки ledger
     * account_closure). Идемпотентно: при нулевых балансах — no-op.
     */
    public function closeAccount(User $user): void;
}
