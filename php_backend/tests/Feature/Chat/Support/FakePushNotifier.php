<?php

declare(strict_types=1);

namespace Tests\Feature\Chat\Support;

use App\Modules\Auth\Models\User;
use App\Support\Contracts\PushNotifierInterface;

/**
 * Фейк PushNotifierInterface для тестов модуля Chat (реализация — модуль D).
 */
class FakePushNotifier implements PushNotifierInterface
{
    /** @var array<int, array{user_id: string, title: string, body: string, data: array<string, mixed>}> */
    public array $sent = [];

    public function send(User $user, string $title, string $body, array $data = []): void
    {
        $this->sent[] = [
            'user_id' => $user->id,
            'title' => $title,
            'body' => $body,
            'data' => $data,
        ];
    }
}
