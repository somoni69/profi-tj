<?php

declare(strict_types=1);

namespace App\Filament\Support;

use App\Enums\VerificationStatus;
use App\Modules\Auth\Models\User;
use App\Modules\Specialist\Models\SpecialistProfile;
use App\Modules\Verification\Models\PassportVerification;
use App\Support\Contracts\PushNotifierInterface;
use Illuminate\Support\Facades\Auth;
use Illuminate\Support\Facades\DB;

/**
 * Решение по KYC-заявке из админки (агент E).
 *
 * Админка — презентационный слой монолита (ROADMAP §3): ей разрешено писать
 * в модели модулей, но бизнес-эффекты выполняются аккуратно: повторное
 * решение запрещено (проверка статуса под lockForUpdate внутри транзакции),
 * пуш — best-effort через PushNotifierInterface (реализация модуля D).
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

            SpecialistProfile::query()->updateOrCreate(
                ['user_id' => $fresh->user_id],
                ['is_verified_passport' => true],
            );

            return $fresh;
        });

        if ($approved === null) {
            return false;
        }

        self::push(
            $approved->user,
            'Паспорт проверен',
            'Ваш паспорт проверен — бейдж «Паспорт проверен» активирован.',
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

        self::push(
            $rejected->user,
            'Паспорт не прошёл проверку',
            'Причина: '.$reason.'. Загрузите новые фото и отправьте заявку повторно.',
            ['verification_id' => $rejected->id, 'status' => VerificationStatus::Rejected->value],
        );

        return true;
    }

    /**
     * Пуш мастеру. Биндинг PushNotifierInterface даёт модуль D (wave-2);
     * пока биндинга нет или драйвер упал — решение по заявке не ломается.
     *
     * @param  array<string, mixed>  $data
     */
    private static function push(User $user, string $title, string $body, array $data = []): void
    {
        if (! app()->bound(PushNotifierInterface::class)) {
            return;
        }

        rescue(
            fn () => app(PushNotifierInterface::class)->send($user, $title, $body, $data),
            report: true,
        );
    }
}
