<?php

declare(strict_types=1);

namespace App\Modules\Specialist\Services;

use App\Modules\Auth\Models\User;
use App\Modules\Specialist\Models\SpecialistProfile;
use App\Support\Contracts\NotificationFeed;
use App\Support\Push\DeliverPushJob;
use Illuminate\Support\Facades\DB;

/**
 * Допуск мастера в ленту приложения и на сайт. Решает админ или модератор.
 */
class SpecialistApprovalService
{
    public function __construct(private readonly NotificationFeed $feed) {}

    /**
     * false — анкеты нет или она уже одобрена.
     */
    public function approve(string $userId): bool
    {
        $done = DB::transaction(function () use ($userId): bool {
            $profile = SpecialistProfile::query()->whereKey($userId)->lockForUpdate()->first();

            if ($profile === null || $profile->approved_at !== null) {
                return false;
            }

            return $profile->forceFill([
                'approved_at' => now(),
                'declined_at' => null,
                'decline_reason' => null,
            ])->save();
        });

        if ($done) {
            $this->notify(
                $userId,
                'specialist_approved',
                ['Анкета одобрена', 'Клиенты видят вас в приложении и на сайте. Можно откликаться на заказы.'],
                ['Анкета тасдиқ шуд', 'Муштариён шуморо дар барнома ва сомона мебинанд. Ба фармоишҳо пешниҳод фиристода метавонед.'],
            );
        }

        return $done;
    }

    /**
     * Отклонить новую анкету или снять с показа одобренную.
     */
    public function decline(string $userId, string $reason): bool
    {
        $done = DB::transaction(function () use ($userId, $reason): bool {
            $profile = SpecialistProfile::query()->whereKey($userId)->lockForUpdate()->first();

            if ($profile === null || $profile->declined_at !== null) {
                return false;
            }

            return $profile->forceFill([
                'approved_at' => null,
                'declined_at' => now(),
                'decline_reason' => $reason,
            ])->save();
        });

        if ($done) {
            $this->notify(
                $userId,
                'specialist_declined',
                ['Анкета не одобрена', "Причина: {$reason}. Исправьте анкету, и мы проверим её снова."],
                ['Анкета тасдиқ нашуд', "Сабаб: {$reason}. Анкетаро ислоҳ кунед, мо онро аз нав месанҷем."],
            );
        }

        return $done;
    }

    /**
     * Мастер исправил анкету: отклонённая снова ждёт проверки. Одобренную и
     * ждущую не трогает.
     */
    public function requeueDeclined(string $userId): void
    {
        SpecialistProfile::query()
            ->whereKey($userId)
            ->whereNotNull('declined_at')
            ->update(['declined_at' => null, 'decline_reason' => null]);
    }

    /**
     * @param  array{0: string, 1: string}  $ru
     * @param  array{0: string, 1: string}  $tg
     */
    private function notify(string $userId, string $type, array $ru, array $tg): void
    {
        $user = User::query()->find($userId);

        if ($user === null) {
            return;
        }

        [$title, $body] = $user->locale === 'tg' ? $tg : $ru;
        $this->feed->record($user, $type, $title, $body);
        rescue(function () use ($user, $type, $title, $body): void {
            DeliverPushJob::dispatch($user, $title, $body, ['type' => $type]);
        });
    }
}
