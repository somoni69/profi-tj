<?php

declare(strict_types=1);

namespace App\Modules\Billing\Services;

use App\Enums\BalanceType;
use App\Enums\BidStatus;
use App\Enums\WalletTransactionType;
use App\Modules\Auth\Models\User;
use App\Modules\Billing\Contracts\WalletServiceInterface;
use App\Modules\Billing\Exceptions\InsufficientBalanceException;
use App\Modules\Billing\Exceptions\RefundNotAllowedException;
use App\Modules\Billing\Models\Wallet;
use App\Modules\Billing\Models\WalletTransaction;
use App\Modules\Billing\Support\Money;
use App\Modules\Billing\Support\PhoneBonusReference;
use App\Modules\Orders\Models\Order;
use App\Modules\Orders\Models\OrderBid;
use Illuminate\Database\Eloquent\Builder;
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
 * - бонусный баланс списывается первым; при смешанном списании — ДВЕ
 *   строки ledger (bonus и real), каждая со своим balance_after;
 * - нехватка средств → InsufficientBalanceException (HTTP 402), балансы
 *   не изменяются;
 * - UPDATE/DELETE ledger запрещены (хуки модели), повторные вызовы
 *   идемпотентны и возвращают существующую строку.
 *
 * Ссылки ledger (ledger неизменяем, поэтому reference_id проставляется
 * СРАЗУ при создании строки, а не после):
 * - chargeForBid:        reference_type='order_bid',    reference_id=order->id
 *   (отклик создаётся ПОСЛЕ списания, поэтому ссылка на заказ; сверка
 *   списание↔отклик — через order_bids.wallet_transaction_id, аудит M6);
 * - chargeForContactOpen: reference_type='contact_open', reference_id=bid->id;
 * - refundBid:           reference_type='order_bid',    reference_id=bid->id
 *   (возврат ссылается на конкретный отклик);
 * - creditTopup:         reference_type='payment_invoice', reference_id=invoice->id;
 * - creditWelcomeBonus:  reference_type='phone_hash', reference_id=UUIDv5(phone)
 *   (один бонус на номер; UUID, потому что колонка reference_id — uuid).
 */
class WalletService implements WalletServiceInterface
{
    public function createWallet(User $user): Wallet
    {
        // Атомарно (аудит M7): гонка двух запросов не даёт 500 —
        // проигравший получает существующую строку. Балансы — forceFill:
        // они не fillable (L1), ledger-сервис — доверенный писатель.
        try {
            $wallet = new Wallet(['user_id' => $user->id]);
            $wallet->forceFill(['balance_tjs' => '0.00', 'bonus_balance_tjs' => '0.00'])->save();

            return $wallet;
        } catch (UniqueConstraintViolationException) {
            return Wallet::query()->where('user_id', $user->id)->firstOrFail();
        }
    }

    public function chargeForBid(User $specialist, Order $order): WalletTransaction
    {
        $price = (string) $order->category->lead_price_tjs;

        return DB::transaction(function () use ($specialist, $order, $price): WalletTransaction {
            $wallet = $this->lockedWallet($specialist->id);

            // Идемпотентность ПОД блокировкой (аудит H2): одно списание
            // на (specialist, order), даже если вызывающая сторона сняла
            // свою блокировку заказа.
            $existing = WalletTransaction::query()
                ->where('user_id', $specialist->id)
                ->where('type', WalletTransactionType::BidCharge)
                ->where('reference_type', 'order_bid')
                ->where('reference_id', $order->id)
                ->orderBy('created_at')
                ->orderBy('id')
                ->get();

            if ($existing->isNotEmpty()) {
                return $existing->last();
            }

            return $this->debit(
                $wallet,
                Money::toCents($price),
                WalletTransactionType::BidCharge,
                'order_bid',
                $order->id,
                "Отклик на заказ «{$order->title}» ({$price} TJS)",
            );
        }, 3);
    }

    public function chargeForContactOpen(User $specialist, Order $order, OrderBid $bid): WalletTransaction
    {
        // Порядок блокировок bid→wallet — как в refundBid (аудит M5):
        // инверсия порядков давала взаимоблокировку; attempts ретраят deadlock.
        return DB::transaction(function () use ($specialist, $order, $bid): WalletTransaction {
            $bid = OrderBid::query()->whereKey($bid->id)->lockForUpdate()->firstOrFail();

            $wallet = $this->lockedWallet($specialist->id);

            // Идемпотентность ПОД блокировкой, в рамках (specialist, order).
            $existing = WalletTransaction::query()
                ->where('user_id', $specialist->id)
                ->where('type', WalletTransactionType::BidCharge)
                ->where('reference_type', 'contact_open')
                ->where('reference_id', $bid->id)
                ->first();

            if ($existing !== null) {
                return $existing;
            }

            $price = (string) $order->category->contact_open_price_tjs;

            return $this->debit(
                $wallet,
                Money::toCents($price),
                WalletTransactionType::BidCharge,
                'contact_open',
                $bid->id,
                "Открытие контакта по заказу «{$order->title}» ({$price} TJS)",
            );
        }, 3);
    }

    public function refundBid(OrderBid $bid): WalletTransaction
    {
        return DB::transaction(function () use ($bid): WalletTransaction {
            $bid = OrderBid::query()->whereKey($bid->id)->lockForUpdate()->firstOrFail();

            // Идемпотентность: возврат уже оформлен (строка ledger пишется
            // до смены статуса в одной транзакции, поэтому наличие строки —
            // эквивалент status=refunded).
            $existing = WalletTransaction::query()
                ->where('user_id', $bid->specialist_id)
                ->where('type', WalletTransactionType::BidRefund)
                ->where('reference_type', 'order_bid')
                ->where('reference_id', $bid->id)
                ->first();

            if ($existing !== null) {
                if ($bid->status !== BidStatus::Refunded) {
                    $bid->update(['status' => BidStatus::Refunded]);
                }

                return $existing;
            }

            // Контакты уже открыты или мастер выбран — лид оказан, деньги не возвращаем.
            // Статус Rejected после choose() не стирает факт contact_open в ledger.
            if (in_array($bid->status, [BidStatus::ContactsExchanged, BidStatus::Accepted], true)
                || $this->contactsWereOpened($bid)) {
                throw new RefundNotAllowedException($bid->id);
            }

            // Строки списания за отклик (могут быть ДВЕ: bonus + real).
            $charges = WalletTransaction::query()
                ->where('user_id', $bid->specialist_id)
                ->where('type', WalletTransactionType::BidCharge)
                ->where('reference_type', 'order_bid')
                ->where('reference_id', $bid->order_id)
                ->orderBy('created_at')
                ->orderBy('id')
                ->get();

            // Fallback: отклик связан с конкретной строкой списания напрямую.
            if ($charges->isEmpty() && $bid->wallet_transaction_id !== null) {
                $linked = WalletTransaction::query()->find($bid->wallet_transaction_id);

                if ($linked !== null && $linked->type === WalletTransactionType::BidCharge) {
                    $charges = collect([$linked]);
                }
            }

            if ($charges->isEmpty()) {
                throw new RuntimeException("refundBid: не найдено списание за отклик {$bid->id}.");
            }

            $wallet = $this->lockedWallet($bid->specialist_id);
            $refund = null;

            foreach ($charges as $charge) {
                // Возврат строго на тот balance_type, с которого списано.
                $refund = $this->credit(
                    $wallet,
                    abs(Money::toCents($charge->amount_tjs)),
                    WalletTransactionType::BidRefund,
                    $charge->balance_type,
                    'order_bid',
                    $bid->id,
                    'Возврат за отклик: контакты не открыты в течение '
                        .config('profi.billing.bid_refund_after_hours', 48).' ч',
                );
            }

            $bid->update(['status' => BidStatus::Refunded]);

            return $refund;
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

    public function creditWelcomeBonus(User $user): WalletTransaction
    {
        return DB::transaction(function () use ($user): WalletTransaction {
            // Welcome-бонус — ровно один раз на пользователя И на номер телефона.
            // reference_id — UUID v5 номера (колонка uuid). SHA-256 hex PostgreSQL
            // не принимает, и начисление на проде падало бы.
            $phoneRef = PhoneBonusReference::id($user->phone);

            $wallet = $this->lockedWallet($user->id);

            $existing = WalletTransaction::query()
                ->where('type', WalletTransactionType::WelcomeBonus)
                ->where(function (Builder $query) use ($user, $phoneRef): void {
                    $query->where('user_id', $user->id);

                    if ($phoneRef !== null) {
                        $query->orWhere(function (Builder $sub) use ($phoneRef): void {
                            $sub->where('reference_type', 'phone_hash')
                                ->where('reference_id', $phoneRef);
                        });
                    }
                })
                ->first();

            if ($existing !== null) {
                return $existing;
            }

            $amount = (string) config('profi.billing.welcome_bonus_tjs', '100.00');

            return $this->credit(
                $wallet,
                Money::toCents($amount),
                WalletTransactionType::WelcomeBonus,
                BalanceType::Bonus,
                $phoneRef !== null ? 'phone_hash' : null,
                $phoneRef,
                'Приветственный бонус за активацию профиля мастера',
            );
        }, 3);
    }

    public function closeAccount(User $user): void
    {
        DB::transaction(function () use ($user): void {
            $wallet = $this->lockedWallet($user->id);

            $total = Money::toCents($wallet->bonus_balance_tjs) + Money::toCents($wallet->balance_tjs);

            if ($total <= 0) {
                return;
            }

            $this->debit(
                $wallet,
                $total,
                WalletTransactionType::AccountClosure,
                'account',
                $user->id,
                'Списание остатка баланса при удалении аккаунта',
            );
        }, 3);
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

    private function contactsWereOpened(OrderBid $bid): bool
    {
        return WalletTransaction::query()
            ->where('user_id', $bid->specialist_id)
            ->where('type', WalletTransactionType::BidCharge)
            ->where('reference_type', 'contact_open')
            ->where('reference_id', $bid->id)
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
