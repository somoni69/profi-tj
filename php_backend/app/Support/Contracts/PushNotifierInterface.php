<?php

declare(strict_types=1);

namespace App\Support\Contracts;

use App\Modules\Auth\Models\User;

/**
 * Push-уведомления (FCM). Драйвер: log (local/testing) | fcm (prod),
 * см. config('profi.push.driver'). Реализация — wave-2 (SendPushJob).
 */
interface PushNotifierInterface
{
    /**
     * @param  array<string, mixed>  $data  payload (order_id, chat_id и т.п.)
     */
    public function send(User $user, string $title, string $body, array $data = []): void;
}
