<?php

declare(strict_types=1);

namespace App\Modules\Billing\Services;

use App\Enums\PurchaseKind;
use App\Enums\PurchaseStatus;
use App\Modules\Auth\Models\User;
use App\Modules\Billing\Models\Purchase;
use App\Modules\Chat\Contracts\ChatServiceInterface;
use App\Modules\Specialist\Contracts\SpecialistDirectory;
use App\Support\Contracts\NotificationFeed;
use App\Support\Push\DeliverPushJob;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\ValidationException;

/**
 * Заявки на оплату: человек переводит деньги по реквизитам, оператор
 * подтверждает, и только тогда открывается чат, пакет или тариф.
 */
class PurchaseService
{
    public function __construct(
        private readonly ResponseLedger $ledger,
        private readonly ChatServiceInterface $chats,
        private readonly SpecialistDirectory $specialists,
        private readonly NotificationFeed $feed,
    ) {}

    /**
     * Повторная заявка на то же самое возвращает прежнюю, пока её не разобрали.
     *
     * @param  array{kind: string, plan_code?: string|null, specialist_id?: string|null, comment?: string|null}  $data
     */
    public function request(User $user, array $data): Purchase
    {
        $kind = PurchaseKind::from($data['kind']);

        // Договорную цену компании сообщает оператор, остальным нужны реквизиты.
        if ($kind !== PurchaseKind::Company && blank(config('profi.billing.payment_details'))) {
            abort(503, 'Оплата пока не настроена. Попробуйте позже.');
        }

        $terms = match ($kind) {
            PurchaseKind::Chat => $this->chatTerms($user, (string) $data['specialist_id']),
            PurchaseKind::Responses => $this->packTerms($user, (string) $data['plan_code']),
            PurchaseKind::Company => $this->companyTerms($user),
        };

        return DB::transaction(function () use ($user, $kind, $terms, $data): Purchase {
            // Два нажатия подряд не должны создать две заявки.
            User::query()->whereKey($user->id)->lockForUpdate()->firstOrFail();

            $existing = Purchase::query()
                ->where('user_id', $user->id)
                ->where('kind', $kind)
                ->where('status', PurchaseStatus::Pending)
                ->where('plan_code', $terms['plan_code'] ?? null)
                ->where('specialist_id', $terms['specialist_id'] ?? null)
                ->first();

            return $existing ?? Purchase::query()->create([
                ...$terms,
                'user_id' => $user->id,
                'kind' => $kind,
                'comment' => $data['comment'] ?? null,
                'status' => PurchaseStatus::Pending,
            ]);
        });
    }

    /**
     * Оператор увидел перевод. Для компании он же указывает цену и срок.
     */
    public function markPaid(Purchase $purchase, User $operator, ?string $amountTjs = null, ?int $periodDays = null): Purchase
    {
        $purchase = DB::transaction(function () use ($purchase, $operator, $amountTjs, $periodDays): Purchase {
            $locked = $this->lockPending($purchase);

            if ($locked->kind === PurchaseKind::Company) {
                if ($amountTjs === null || $periodDays === null) {
                    throw ValidationException::withMessages(['purchase' => 'Укажите цену и срок тарифа компании.']);
                }

                $locked->fill(['amount_tjs' => $amountTjs, 'period_days' => $periodDays]);
            }

            $locked->fill([
                'status' => PurchaseStatus::Paid,
                'decided_by' => $operator->id,
                'decided_at' => now(),
            ])->save();

            match ($locked->kind) {
                PurchaseKind::Chat => $this->openChat($locked),
                PurchaseKind::Responses => $this->ledger->addForPurchase($locked->user_id, (int) $locked->responses, $locked->id),
                PurchaseKind::Company => $this->ledger->extendCompany($locked->user_id, (int) $locked->period_days),
            };

            return $locked;
        }, 3);

        [$ru, $tg] = match ($purchase->kind) {
            PurchaseKind::Chat => ['Чат с мастером открыт. Можно писать.', 'Чат бо усто кушода шуд. Метавонед нависед.'],
            PurchaseKind::Responses => ["Начислено откликов: {$purchase->responses}.", "Пешниҳодҳо илова шуданд: {$purchase->responses}."],
            PurchaseKind::Company => ["Тариф компании включён на {$purchase->period_days} дн.", "Тарифи ширкат барои {$purchase->period_days} рӯз фаъол шуд."],
        };
        $this->notify($purchase, 'purchase_paid', ['Оплата подтверждена', $ru], ['Пардохт тасдиқ шуд', $tg]);

        return $purchase;
    }

    public function reject(Purchase $purchase, User $operator, string $reason): Purchase
    {
        $purchase = DB::transaction(function () use ($purchase, $operator, $reason): Purchase {
            $locked = $this->lockPending($purchase);
            $locked->fill([
                'status' => PurchaseStatus::Rejected,
                'reject_reason' => $reason,
                'decided_by' => $operator->id,
                'decided_at' => now(),
            ])->save();

            return $locked;
        });

        $this->notify(
            $purchase,
            'purchase_rejected',
            ['Оплата не подтверждена', "Причина: {$reason}"],
            ['Пардохт тасдиқ нашуд', "Сабаб: {$reason}"],
        );

        return $purchase;
    }

    /**
     * @return array<string, mixed>
     */
    private function chatTerms(User $user, string $specialistId): array
    {
        if ($specialistId === $user->id) {
            throw ValidationException::withMessages(['specialist_id' => 'Нельзя написать самому себе.']);
        }

        if (! $this->specialists->isPublished($specialistId)) {
            throw ValidationException::withMessages(['specialist_id' => 'Этот мастер сейчас недоступен.']);
        }

        if ($this->chats->findBetween($user->id, $specialistId) !== null) {
            throw ValidationException::withMessages(['specialist_id' => 'Чат с этим мастером уже открыт.']);
        }

        return [
            'specialist_id' => $specialistId,
            'amount_tjs' => (string) config('profi.billing.chat_price_tjs'),
        ];
    }

    /**
     * @return array<string, mixed>
     */
    private function packTerms(User $user, string $code): array
    {
        // Пакет без одобренной анкеты бесполезен: откликаться ещё нельзя.
        if (! $this->specialists->isPublished($user->id)) {
            throw ValidationException::withMessages(['plan_code' => 'Пакет можно купить после одобрения анкеты.']);
        }

        $plan = collect((array) config('profi.billing.plans'))->firstWhere('code', $code);

        if ($plan === null) {
            throw ValidationException::withMessages(['plan_code' => 'Такого пакета нет.']);
        }

        return [
            'plan_code' => $plan['code'],
            'amount_tjs' => $plan['price_tjs'],
            'responses' => $plan['responses'],
        ];
    }

    /**
     * @return array<string, mixed>
     */
    private function companyTerms(User $user): array
    {
        abort_unless($user->is_specialist_activated, 403, 'Тариф компании доступен только мастеру.');

        return [];
    }

    private function openChat(Purchase $purchase): void
    {
        // Пока шёл перевод, мастер удалил аккаунт, заблокирован или снят с
        // показа: открывать не с кем, деньги надо вернуть.
        if ($purchase->specialist_id === null || ! $this->specialists->isPublished($purchase->specialist_id)) {
            throw ValidationException::withMessages(['purchase' => 'Мастер сейчас недоступен клиентам. Отклоните заявку и верните деньги.']);
        }

        $this->chats->openDirect($purchase->user_id, $purchase->specialist_id);
    }

    private function lockPending(Purchase $purchase): Purchase
    {
        $locked = Purchase::query()->whereKey($purchase->id)->lockForUpdate()->firstOrFail();

        if ($locked->status !== PurchaseStatus::Pending) {
            throw ValidationException::withMessages(['purchase' => 'Заявка уже обработана.']);
        }

        return $locked;
    }

    /**
     * @param  array{0: string, 1: string}  $ru
     * @param  array{0: string, 1: string}  $tg
     */
    private function notify(Purchase $purchase, string $type, array $ru, array $tg): void
    {
        $user = $purchase->user;

        if ($user === null) {
            return;
        }

        [$title, $body] = $user->locale === 'tg' ? $tg : $ru;
        $data = ['purchase_id' => $purchase->id, 'kind' => $purchase->kind->value];

        $this->feed->record($user, $type, $title, $body, $data);
        rescue(function () use ($user, $title, $body, $type, $data): void {
            DeliverPushJob::dispatch($user, $title, $body, ['type' => $type, ...$data]);
        });
    }
}
