<?php

declare(strict_types=1);

namespace App\Modules\Notifications\Listeners;

use App\Modules\Auth\Events\AccountDeleted;
use App\Modules\Notifications\Models\UserNotification;

/**
 * Лента удалённого пользователя и чужие записи, где он назван по имени.
 */
class DeleteNotificationsOnAccountDeleted
{
    public function handle(AccountDeleted $event): void
    {
        UserNotification::query()
            ->where('user_id', $event->user->id)
            ->orWhere('actor_id', $event->user->id)
            ->delete();
    }
}
