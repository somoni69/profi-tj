<?php

declare(strict_types=1);

namespace App\Modules\Orders\Services\Push;

use App\Modules\Auth\Models\User;
use App\Support\Contracts\PushNotifierInterface;
use Illuminate\Support\Facades\Log;

/**
 * Log-драйвер push (local/testing): пишет уведомление в лог вместо FCM.
 */
class LogPushNotifier implements PushNotifierInterface
{
    public function send(User $user, string $title, string $body, array $data = []): void
    {
        Log::info('push.sent', [
            'user_id' => $user->id,
            'title' => $title,
            'body' => $body,
            'data' => $data,
        ]);
    }
}
