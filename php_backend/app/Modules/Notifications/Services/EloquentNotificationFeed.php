<?php

declare(strict_types=1);

namespace App\Modules\Notifications\Services;

use App\Modules\Auth\Models\User;
use App\Modules\Notifications\Models\UserNotification;
use App\Support\Contracts\NotificationFeed;
use App\Support\Database\Savepoint;
use Illuminate\Database\UniqueConstraintViolationException;

class EloquentNotificationFeed implements NotificationFeed
{
    public function record(
        User $user,
        string $type,
        string $title,
        string $body,
        array $data = [],
        ?string $actorId = null,
        ?string $dedupeKey = null,
    ): void {
        rescue(function () use ($user, $type, $title, $body, $data, $actorId, $dedupeKey): void {
            try {
                // Savepoint: сбой записи не должен прерывать внешнюю транзакцию
                // (на PostgreSQL ошибка внутри неё отменила бы само действие).
                Savepoint::run(fn () => UserNotification::query()->create([
                    'user_id' => $user->id,
                    'actor_id' => $actorId,
                    'type' => $type,
                    'title' => mb_substr($title, 0, 255),
                    'body' => $body,
                    'data' => $data,
                    'dedupe_key' => $dedupeKey,
                ]));
            } catch (UniqueConstraintViolationException) {
                // Повтор того же события: запись уже есть.
            }
        });
    }
}
