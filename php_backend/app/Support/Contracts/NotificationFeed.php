<?php

declare(strict_types=1);

namespace App\Support\Contracts;

use App\Modules\Auth\Models\User;

/**
 * Лента уведомлений в приложении. Не зависит от push: человек видит событие,
 * даже если уведомления на телефоне выключены или не настроены.
 */
interface NotificationFeed
{
    /**
     * Записать событие в ленту. Best-effort: сбой записи не ломает действие,
     * о котором она сообщает.
     *
     * @param  array<string, mixed>  $data  ссылки для перехода (order_id, bid_id и т.п.)
     * @param  string|null  $actorId  кто назван в тексте: с удалением его аккаунта запись стирается
     * @param  string|null  $dedupeKey  повтор с тем же ключом второй записи не создаёт
     */
    public function record(
        User $user,
        string $type,
        string $title,
        string $body,
        array $data = [],
        ?string $actorId = null,
        ?string $dedupeKey = null,
    ): void;
}
