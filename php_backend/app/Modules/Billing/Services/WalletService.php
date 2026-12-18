<?php

declare(strict_types=1);

namespace App\Modules\Billing\Services;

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
use App\Modules\Billing\Support\Money;
use App\Support\Database\Savepoint;
use Illuminate\Database\UniqueConstraintViolationException;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;
use RuntimeException;

/**
 * Ledger-сервис кошелька — ЕДИНСТВЕННОЕ место, где меняется баланс.
 *
 * Инварианты (ROADMAP §1 правило 3, §4.4):
 * - каждое движение средств — INSERT в wallet_transactions внутри
 *   DB::transaction() с Wallet::lockForUpdate() (на SQLite lock no-op,
 *   на PostgreSQL — SELECT ... FOR UPDATE);
 * - бонусный баланс, если на нём уже есть средства, списывается первым;
 *   приветственные 100 сомони не начисляются (метода выдачи бонуса нет);
 * - при смешанном списании — ДВЕ строки ledger (bonus и real), каждая со своим balance_after;
 * - нехватка средств → InsufficientBalanceException (HTTP 402), балансы
 *   не изменяются;
 * - UPDATE/DELETE ledger запрещены (хуки модели), повторные вызовы
 *   идемпотентны и возвращают существующую строку.
 *
 * Ссылки ledger (ledger неизменяем, поэтому reference_id проставляется
 * СРАЗУ при создании строки, а не после):
 * - chargeForBid:        reference_type='order_bid',    reference_id=order id
 *   (отклик создаётся ПОСЛЕ списания, поэтому ссылка на заказ; сверка
 *   списание↔отклик — через order_bids.wallet_transaction_id, аудит M6);
 * - chargeForContactOpen: reference_type='contact_open', reference_id=bid id;
 * - refundBid:           reference_type='order_bid',    reference_id=bid id
 *   (возврат ссылается на конкретный отклик; статус отклика пишет Orders);
 * - creditTopup:         reference_type='payment_invoice', reference_id=invoice->id;
 * - closeAccount:        reference_type='account',        reference_id=user id
 *   (маркер закрытия пишется ВСЕГДА, даже при нулевом остатке).
 */
class WalletService implements WalletServiceInterface
{
    public function createWallet(User $user): Wallet
    {
        // Атомарно (аудит M7): гонка двух запросов не даёт 500 —
        // проигравший получает существующую строку. Балансы — forceFill:
        // они не fillable (L1), ledger-сервис — доверенный писатель.
        try {
            // Savepoint: конфликт уникальности не должен прерывать внешнюю
            // транзакцию (на PostgreSQL ошибка abort'ит её — catch ниже получил бы
            // 25P02 вместо исходной ошибки).
            $wallet = Savepoint::run(function () use ($user): Wallet {
                $created = new Wallet(['user_id' => $user->id]);
                $created->forceFill(['balance_tjs' => '0.00', 'bonus_balance_tjs' => '0.00'])->save();

                return $created;
            });

            return $wallet;
        } catch (UniqueConstraintViolationException) {
            return Wallet::query()->where('user_id', $user->id)->firstOrFail();
        }
    }

    public function chargeForBid(BidCharge $charge): WalletTransaction
    {
        return DB::transaction(function () use ($charge): WalletTransaction {
            $wallet = $this->lockedWallet($charge->specialistId);

            // Идемпотентность ПОД блокировкой (аудит H2): одно списание
            // на (specialist, order), даже если вызывающая сторона сняла
            // свою блокировку заказа.
            $existing = WalletTransaction::query()
                ->where('user_id', $charge->specialistId)
                ->where('type', WalletTransactionType::BidCharge)
                ->where('reference_type', 'order_bid')
                ->where('reference_id', $charge->orderId)
                ->orderBy('created_at')
                ->orderBy('id')
                ->get();

            if ($existing->isNotEmpty()) {
                return $existing->last();
            }

            return $this->debit(
                $wallet,
                Money::toCents($charge->amountTjs),
                WalletTransactionType::BidCharge,
                'order_bid',
                $charge->orderId,
                "Отклик на заказ «{$charge->orderTitle}» ({$charge->amountTjs} TJS)",
            );
        }, 3);
    }

    public function chargeForContactOpen(ContactOpenCharge $charge): WalletTransaction
    {
        // Кошелёк блокирует вызывающая сторона после блокировки отклика.
        // Идемпотентность — строка ledger, не строка order_bids.
        return DB::transaction(function () use ($charge): WalletTransaction {
            $wallet = $this->lockedWallet($charge->specialistId);

            $existing = WalletTransaction::query()
                ->where('user_id', $charge->specialistId)
                ->where('type', WalletTransactionType::BidCharge)
                ->where('reference_type', 'contact_open')
                ->where('reference_id', $charge->bidId)
                ->first();

            if ($existing !== null) {
                return $existing;
            }

            return $this->debit(
                $wallet,
                Money::toCents($charge->amountTjs),
                WalletTransactionType::BidCharge,
                'contact_open',
                $charge->bidId,
                "Открытие контакта по заказу «{$charge->orderTitle}» ({$charge->amountTjs} TJS)",
            );
        }, 3);
    }

    public function refundBid(BidRefund $refund): WalletTransaction
    {
        return DB::transaction(function () use ($refund): WalletTransaction {
            // Статус пришёл от Orders под его блокировкой отклика.
            if (in_array($refund->status, [BidStatus::ContactsExchanged, BidStatus::Accepted], true)) {
                throw new RefundNotAllowedException($refund->bidId);
            }

            // Идемпотентность и проверка contact_open — под блокировкой кошелька.
            $wallet = $this->lockedWallet($refund->specialistId);

            // Кошелёк закрыт при удалении аккаунта: возврат воскресил бы
            // баланс удалённого пользователя.
            $closed = WalletTransaction::query()
                ->where('user_id', $refund->specialistId)
                ->where('type', WalletTransactionType::AccountClosure)
                ->exists();

            if ($closed) {
                throw new RefundNotAllowedException($refund->bidId);
            }

            $existing = WalletTransaction::query()
                ->where('user_id', $refund->specialistId)
                ->where('type', WalletTransactionType::BidRefund)
                ->where('reference_type', 'order_bid')
                ->where('reference_id', $refund->bidId)
                ->first();

            if ($existing !== null) {
                return $existing;
            }

            // Статус Rejected после choose() не стирает факт contact_open в ledger.
            if ($this->contactsWereOpened($refund->specialistId, $refund->bidId)) {
                throw new RefundNotAllowedException($refund->bidId);
            }

            // Строки списания за отклик (могут быть ДВЕ: bonus + real).
            $charges = WalletTransaction::query()
                ->where('user_id', $refund->specialistId)
                ->where('type', WalletTransactionType::BidCharge)
                ->where('reference_type', 'order_bid')
                ->where('reference_id', $refund->orderId)
                ->orderBy('created_at')
                ->orderBy('id')
                ->get();

            // Fallback: отклик связан с конкретной строкой списания напрямую.
            if ($charges->isEmpty() && $refund->walletTransactionId !== null) {
                $linked = WalletTransaction::query()->find($refund->walletTransactionId);

                if ($linked !== null
                    && $linked->type === WalletTransactionType::BidCharge
                    && $linked->user_id === $refund->specialistId) {
                    $charges = collect([$linked]);
                }
            }

            if ($charges->isEmpty()) {
                throw new RuntimeException("refundBid: не найдено списание за отклик {$refund->bidId}.");
            }

            $credited = null;

            foreach ($charges as $charge) {
                // Возврат строго на тот balance_type, с которого списано.
                $credited = $this->credit(
                    $wallet,
                    abs(Money::toCents($charge->amount_tjs)),
                    WalletTransactionType::BidRefund,
                    $charge->balance_type,
                    'order_bid',
                    $refund->bidId,
                    'Возврат за отклик: контакты не открыты в течение '
                        .config('profi.billing.bid_refund_after_hours', 48).' ч',
                );
            }

            return $credited;
        }, 3);
    }

    public function creditTopup(User $user, string $amountTjs, string $referenceId, string $provider): WalletTransaction
    {
        return DB::transaction(function () use ($user, $amountTjs, $referenceId, $provider): WalletTransaction {
            $wallet = $this->lockedWallet($user->id);

            // Идемпотентность ПОД блокировкой по referenceId (invoice->id):
            // повторный вебхук не зачисляет средства дважды.
            $existing = WalletTransaction::query()
                ->where('user_id', $user->id)
                ->where('type', WalletTransactionType::Topup)
                ->where('reference_type', 'payment_invoice')
                ->where('reference_id', $referenceId)
                ->first();

            if ($existing !== null) {
                return $existing;
            }

            return $this->credit(
                $wallet,
                Money::toCents($amountTjs),
                WalletTransactionType::Topup,
                BalanceType::Real,
                'payment_invoice',
                $referenceId,
                "Пополнение баланса через {$provider}",
            );
        }, 3);
    }

    /**
     * Закрытие кошелька при удалении аккаунта.
     *
     * Остаток списывается (бонус первым) и ВСЕГДА пишется маркер закрытия
     * account_closure (balance_type=real, reference_type='account',
     * reference_id=id пользователя) — даже при нулевом остатке (аудит B-M4).
     *
     * Почему маркер обязателен при нуле: refundBid() запрещает возврат по
     * exists() строки account_closure. Без маркера крон возврата откликов
     * начислил бы деньги на кошелёк уже удалённого аккаунта.
     *
     * Инвариант debit() («сумма списания положительна») НЕ ослаблен: при
     * нулевой сумме маркер пишется отдельным приватным методом напрямую
     * в ledger (appendLedger), без изменения балансов.
     *
     * Идемпотентно: повторный вызов не создаёт вторую строку — маркер ищется
     * под блокировкой кошелька, а UNIQUE(user_id, type, reference_type,
     * reference_id, balance_type) страхует от гонки.
     */
    public function closeAccount(User $user): void
    {
        DB::transaction(function () use ($user): void {
            $wallet = $this->lockedWallet($user->id);

            // Кошелёк уже закрыт — повторный вызов ничего не пишет.
            if ($this->closureMarkerExists($user->id)) {
                return;
            }

            $total = Money::toCents($wallet->bonus_balance_tjs) + Money::toCents($wallet->balance_tjs);

            if ($total > 0) {
                $this->debit(
                    $wallet,
                    $total,
                    WalletTransactionType::AccountClosure,
                    'account',
                    $user->id,
                    'Списание остатка баланса при удалении аккаунта',
                );
            }

            // Маркер закрытия на real-балансе — ровно одна строка на аккаунт.
            // Если real-остаток был списан debit() выше, строка уже есть.
            if (! $this->closureMarkerExists($user->id, BalanceType::Real)) {
                $this->appendClosureMarker($wallet, $user->id);
            }
        }, 3);
    }

    /**
     * Есть ли строка закрытия кошелька у пользователя.
     *
     * @param  BalanceType|null  $balanceType  null — любой баланс (bonus/real).
     */
    private function closureMarkerExists(string $userId, ?BalanceType $balanceType = null): bool
    {
        $query = WalletTransaction::query()
            ->where('user_id', $userId)
            ->where('type', WalletTransactionType::AccountClosure)
            ->where('reference_type', 'account')
            ->where('reference_id', $userId);

        if ($balanceType !== null) {
            $query->where('balance_type', $balanceType);
        }

        return $query->exists();
    }

    /**
     * Маркер закрытия кошелька без движения денег (остаток 0.00).
     *
     * Пишется напрямую в ledger: debit() для нулевой суммы запрещён
     * инвариантом «сумма списания должна быть положительной».
     */
    private function appendClosureMarker(Wallet $wallet, string $userId): WalletTransaction
    {
        return $this->appendLedger(
            $wallet,
            WalletTransactionType::AccountClosure,
            0,
            BalanceType::Real,
            'account',
            $userId,
            'Закрытие кошелька при удалении аккаунта',
        );
    }

    /**
     * Кошелёк под блокировкой строки. Вызывать ТОЛЬКО внутри DB::transaction.
     * Создание отсутствующего кошелька — во вложенном savepoint: unique-конфликт
     * на PostgreSQL иначе абортит всю внешнюю транзакцию.
     */
    private function lockedWallet(string $userId): Wallet
    {
        $wallet = Wallet::query()->where('user_id', $userId)->lockForUpdate()->first();

        if ($wallet !== null) {
            return $wallet;
        }

        try {
            DB::transaction(function () use ($userId): void {
                $created = new Wallet(['user_id' => $userId]);
                $created->forceFill(['balance_tjs' => '0.00', 'bonus_balance_tjs' => '0.00'])->save();
            });
        } catch (UniqueConstraintViolationException) {
            // Параллельный запрос уже создал кошелёк.
        }

        return Wallet::query()->where('user_id', $userId)->lockForUpdate()->firstOrFail();
    }

    private function contactsWereOpened(string $specialistId, string $bidId): bool
    {
        return WalletTransaction::query()
            ->where('user_id', $specialistId)
            ->where('type', WalletTransactionType::BidCharge)
            ->where('reference_type', 'contact_open')
            ->where('reference_id', $bidId)
            ->exists();
    }

    /**
     * Списание с бонусного баланса первым, остаток — с real.
     * При нехватке — InsufficientBalanceException ДО любых мутаций.
     * Возвращает последнюю созданную строку ledger (при смешанном
     * списании — real-строку; bonus-строка находится по той же reference).
     */
    private function debit(
        Wallet $wallet,
        int $amountCents,
        WalletTransactionType $type,
        string $referenceType,
        ?string $referenceId,
        string $description,
    ): WalletTransaction {
        if ($amountCents <= 0) {
            throw new RuntimeException('debit: сумма списания должна быть положительной.');
        }

        $bonus = Money::toCents($wallet->bonus_balance_tjs);
        $real = Money::toCents($wallet->balance_tjs);

        if ($bonus + $real < $amountCents) {
            throw new InsufficientBalanceException(
                Money::format($amountCents),
                Money::format($bonus + $real),
            );
        }

        $fromBonus = min($bonus, $amountCents);
        $fromReal = $amountCents - $fromBonus;

        $wallet->bonus_balance_tjs = Money::format($bonus - $fromBonus);
        $wallet->balance_tjs = Money::format($real - $fromReal);
        $wallet->save();

        $last = null;

        if ($fromBonus > 0) {
            $last = $this->appendLedger(
                $wallet,
                $type,
                -$fromBonus,
                BalanceType::Bonus,
                $referenceType,
                $referenceId,
                $description,
            );
        }

        if ($fromReal > 0) {
            $last = $this->appendLedger(
                $wallet,
                $type,
                -$fromReal,
                BalanceType::Real,
                $referenceType,
                $referenceId,
                $description,
            );
        }

        return $last;
    }

    /**
     * Начисление на указанный баланс + строка ledger.
     */
    private function credit(
        Wallet $wallet,
        int $amountCents,
        WalletTransactionType $type,
        BalanceType $balanceType,
        ?string $referenceType,
        ?string $referenceId,
        string $description,
    ): WalletTransaction {
        if ($amountCents <= 0) {
            throw new RuntimeException('credit: сумма начисления должна быть положительной.');
        }

        $column = $balanceType === BalanceType::Bonus ? 'bonus_balance_tjs' : 'balance_tjs';
        $wallet->{$column} = Money::format(Money::toCents($wallet->{$column}) + $amountCents);
        $wallet->save();

        return $this->appendLedger($wallet, $type, $amountCents, $balanceType, $referenceType, $referenceId, $description);
    }

    private function appendLedger(
        Wallet $wallet,
        WalletTransactionType $type,
        int $amountCents,
        BalanceType $balanceType,
        ?string $referenceType,
        ?string $referenceId,
        string $description,
    ): WalletTransaction {
        if ($referenceId !== null && ! Str::isUuid($referenceId)) {
            throw new RuntimeException('wallet reference_id must be a UUID.');
        }

        return WalletTransaction::create([
            'user_id' => $wallet->user_id,
            'type' => $type,
            'amount_tjs' => Money::format($amountCents),
            'balance_type' => $balanceType,
            'balance_after_tjs' => $balanceType === BalanceType::Bonus
                ? $wallet->bonus_balance_tjs
                : $wallet->balance_tjs,
            'reference_type' => $referenceType,
            'reference_id' => $referenceId,
            'description' => mb_substr($description, 0, 255),
        ]);
    }
}
