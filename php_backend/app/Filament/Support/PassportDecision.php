<?php

declare(strict_types=1);

namespace App\Filament\Support;

use App\Enums\VerificationStatus;
use App\Modules\Auth\Models\User;
use App\Modules\Verification\Events\VerificationApproved;
use App\Modules\Verification\Events\VerificationRevoked;
use App\Modules\Verification\Models\PassportVerification;
use App\Support\Contracts\NotificationFeed;
use App\Support\Contracts\PushNotifierInterface;
use App\Support\Push\DeliverPushJob;
use Illuminate\Support\Facades\Auth;
use Illuminate\Support\Facades\DB;

/**
 * Решение по KYC-заявке из админки (агент E).
 *
 * Админка — презентационный слой монолита (ROADMAP §3): бизнес-эффекты
 * выполняются аккуратно: повторное решение запрещено (проверка статуса
 * под lockForUpdate внутри транзакции), бейдж выдаёт/снимает модуль
 * Specialist через события (аудит L7), пуш — best-effort.
 */
final class PassportDecision
{
    /**
     * Одобрить заявку. Возвращает false, если заявка уже обработана.
     */
    public static function approve(PassportVerification $record): bool
    {
        /** @var PassportVerification|null $approved */
        $approved = DB::transaction(function () use ($record): ?PassportVerification {
            $fresh = PassportVerification::query()
                ->whereKey($record->getKey())
                ->lockForUpdate()
                ->first();

            if ($fresh === null || $fresh->status !== VerificationStatus::Pending) {
                return null;
            }

            $fresh->update([
                'status' => VerificationStatus::Approved,
                'rejection_reason' => null,
                'reviewed_by' => Auth::id(),
                'reviewed_at' => now(),
            ]);

            VerificationApproved::dispatch($fresh);

            return $fresh;
        });

        if ($approved === null) {
            return false;
        }

        $tg = ($approved->user->locale ?? 'ru') === 'tg';

        self::notify(
            $approved->user,
            'verification_approved',
            $tg ? 'Санҷида шуд' : 'Проверено',
            $tg
                ? 'Нишони «Санҷида шуд» дар профили шумо фаъол гардид.'
                : 'Бейдж «Проверено» появился в вашем профиле.',
            ['verification_id' => $approved->id, 'status' => VerificationStatus::Approved->value],
        );

        return true;
    }

    /**
     * Отклонить заявку с обязательной причиной. false — уже обработана.
     */
    public static function reject(PassportVerification $record, string $reason): bool
    {
        /** @var PassportVerification|null $rejected */
        $rejected = DB::transaction(function () use ($record, $reason): ?PassportVerification {
            $fresh = PassportVerification::query()
                ->whereKey($record->getKey())
                ->lockForUpdate()
                ->first();

            if ($fresh === null || $fresh->status !== VerificationStatus::Pending) {
                return null;
            }

            $fresh->update([
                'status' => VerificationStatus::Rejected,
                'rejection_reason' => $reason,
                'reviewed_by' => Auth::id(),
                'reviewed_at' => now(),
            ]);

            return $fresh;
        });

        if ($rejected === null) {
            return false;
        }

        $tg = ($rejected->user->locale ?? 'ru') === 'tg';

        self::notify(
            $rejected->user,
            'verification_rejected',
            $tg ? 'Санҷиш нагузашт' : 'Проверка не пройдена',
            $tg
                ? 'Сабаб: '.$reason.'. Акси нав бор кунед ва дархостро аз нав фиристед.'
                : 'Причина: '.$reason.'. Загрузите новые фото и отправьте заявку повторно.',
            ['verification_id' => $rejected->id, 'status' => VerificationStatus::Rejected->value],
        );

        return true;
    }

    /**
     * Отозвать бейдж у одобренной заявки (аудит M16): статус → rejected,
     * is_verified_passport сбрасывается, мастер может подать заново.
     * false — заявка не в статусе approved.
     */
    public static function revoke(PassportVerification $record, string $reason): bool
    {
        /** @var PassportVerification|null $revoked */
        $revoked = DB::transaction(function () use ($record, $reason): ?PassportVerification {
            $fresh = PassportVerification::query()
                ->whereKey($record->getKey())
                ->lockForUpdate()
                ->first();

            if ($fresh === null || $fresh->status !== VerificationStatus::Approved) {
                return null;
            }

            $fresh->update([
                'status' => VerificationStatus::Rejected,
                'rejection_reason' => $reason,
                'reviewed_by' => Auth::id(),
                'reviewed_at' => now(),
            ]);

            VerificationRevoked::dispatch($fresh);

            return $fresh;
        });

        if ($revoked === null) {
            return false;
        }

        $tg = ($revoked->user->locale ?? 'ru') === 'tg';

        self::notify(
            $revoked->user,
            'verification_revoked',
            $tg ? 'Нишони «Санҷида шуд» бозпас гирифта шуд' : 'Бейдж «Проверено» отозван',
            $tg
                ? 'Сабаб: '.$reason.'. Акси нав бор кунед ва дархостро аз нав фиристед.'
                : 'Причина: '.$reason.'. Загрузите новые фото и отправьте заявку повторно.',
            ['verification_id' => $revoked->id, 'status' => VerificationStatus::Rejected->value],
        );

        return true;
    }

    /**
     * Решение мастеру: запись в ленту и push. Best-effort: пока драйвер push
     * не привязан или упал, решение по заявке не ломается.
     *
     * @param  array<string, mixed>  $data
     */
    private static function notify(?User $user, string $type, string $title, string $body, array $data = []): void
    {
        // Аккаунт удалён, пока заявка ждала решения: сообщать некому.
        if ($user === null) {
            return;
        }

        app(NotificationFeed::class)->record($user, $type, $title, $body, $data);

        if (! app()->bound(PushNotifierInterface::class)) {
            return;
        }

        rescue(function () use ($user, $title, $body, $data): void {
            DeliverPushJob::dispatch($user, $title, $body, $data);
        }, report: true);
    }
}
