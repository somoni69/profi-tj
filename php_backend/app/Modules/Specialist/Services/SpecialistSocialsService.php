<?php

declare(strict_types=1);

namespace App\Modules\Specialist\Services;

use App\Modules\Auth\Models\User;
use App\Modules\Specialist\Models\SpecialistProfile;
use App\Support\Contracts\NotificationFeed;
use App\Support\Contracts\PushNotifierInterface;
use App\Support\Push\DeliverPushJob;
use Illuminate\Support\Facades\DB;

/**
 * Бейдж «Проверено»: есть, пока у мастера указан Instagram или Telegram и
 * админ бейдж не отозвал. Вернуть отозванный может только админ.
 *
 * Имена и бейдж меняются вместе под блокировкой строки анкеты.
 */
class SpecialistSocialsService
{
    public function __construct(private readonly NotificationFeed $feed) {}

    public function update(string $userId, ?string $instagram, ?string $telegram): SpecialistProfile
    {
        return DB::transaction(function () use ($userId, $instagram, $telegram): SpecialistProfile {
            // Удаление аккаунта блокирует ту же строку: запрос, пришедший вместе
            // с ним, не допишет имена в уже обезличенную анкету.
            User::query()->whereKey($userId)->lockForUpdate()->firstOrFail();

            SpecialistProfile::query()->firstOrCreate(
                ['user_id' => $userId],
                ['service_radius_km' => (int) config('profi.geo.default_radius_km')],
            );

            $profile = SpecialistProfile::query()->whereKey($userId)->lockForUpdate()->firstOrFail();

            // Ничего не поменялось: бейдж, полученный раньше по паспорту, остаётся.
            if ($profile->instagram_username === $instagram && $profile->telegram_username === $telegram) {
                return $profile;
            }

            $attached = $instagram !== null || $telegram !== null;
            $hasNew = ($instagram !== null && $instagram !== $profile->instagram_username)
                || ($telegram !== null && $telegram !== $profile->telegram_username);

            $profile->forceFill([
                'instagram_username' => $instagram,
                'telegram_username' => $telegram,
                'socials_added_at' => match (true) {
                    ! $attached => null,
                    $hasNew => now(),
                    default => $profile->socials_added_at,
                },
                'is_verified_passport' => $attached && $profile->badge_revoked_at === null,
            ])->save();

            return $profile;
        });
    }

    /**
     * Отозвать бейдж. false — у мастера его нет.
     */
    public function revoke(string $userId, string $reason): bool
    {
        $revoked = DB::transaction(function () use ($userId, $reason): bool {
            $profile = SpecialistProfile::query()->whereKey($userId)->lockForUpdate()->first();

            if ($profile === null || ! $profile->is_verified_passport) {
                return false;
            }

            return $profile->forceFill([
                'is_verified_passport' => false,
                'badge_revoked_at' => now(),
                'badge_revoked_reason' => $reason,
            ])->save();
        });

        if ($revoked) {
            $this->notify(
                $userId,
                'verification_revoked',
                'rejected',
                ['Бейдж «Проверено» отозван', "Причина: {$reason}. Вернуть бейдж может только администратор."],
                ['Нишони «Санҷида шуд» бозпас гирифта шуд', "Сабаб: {$reason}. Нишонро танҳо маъмур баргардонда метавонад."],
            );
        }

        return $revoked;
    }

    /**
     * Вернуть отозванный бейдж. false — он не отозван или имён уже нет.
     */
    public function restore(string $userId): bool
    {
        $restored = DB::transaction(function () use ($userId): bool {
            $profile = SpecialistProfile::query()->whereKey($userId)->lockForUpdate()->first();

            if ($profile === null
                || $profile->badge_revoked_at === null
                || ($profile->instagram_username === null && $profile->telegram_username === null)) {
                return false;
            }

            return $profile->forceFill([
                'is_verified_passport' => true,
                'badge_revoked_at' => null,
                'badge_revoked_reason' => null,
            ])->save();
        });

        if ($restored) {
            $this->notify(
                $userId,
                'verification_approved',
                'approved',
                ['Проверено', 'Бейдж «Проверено» снова в вашем профиле.'],
                ['Санҷида шуд', 'Нишони «Санҷида шуд» дубора дар профили шумо аст.'],
            );
        }

        return $restored;
    }

    /**
     * Запись в ленту и push. Сбой push решение админа не отменяет.
     *
     * @param  array{0: string, 1: string}  $ru  заголовок и текст
     * @param  array{0: string, 1: string}  $tg
     */
    private function notify(string $userId, string $type, string $status, array $ru, array $tg): void
    {
        $user = User::query()->find($userId);

        // Аккаунт удалён: сообщать некому.
        if ($user === null) {
            return;
        }

        [$title, $body] = $user->locale === 'tg' ? $tg : $ru;

        // По verification_id приложение узнаёт push о проверке.
        $data = ['verification_id' => $userId, 'status' => $status];

        $this->feed->record($user, $type, $title, $body, $data);

        if (! app()->bound(PushNotifierInterface::class)) {
            return;
        }

        rescue(function () use ($user, $title, $body, $data): void {
            DeliverPushJob::dispatch($user, $title, $body, $data);
        });
    }
}
