<?php

declare(strict_types=1);

namespace App\Support\Push;

use App\Modules\Auth\Models\User;
use App\Support\Contracts\PushNotifierInterface;
use Illuminate\Bus\Queueable;
use Illuminate\Contracts\Queue\ShouldQueue;
use Illuminate\Foundation\Bus\Dispatchable;
use Illuminate\Queue\InteractsWithQueue;
use Illuminate\Queue\SerializesModels;

/**
 * Отправка одного push в очереди: FCM (токен + отправка) не должен держать
 * HTTP-запрос и транзакцию с блокировками.
 *
 * Очередь — обычная (default): чат, проверка паспорта и пополнение — личные
 * уведомления, им нельзя ждать массовую рассылку из low.
 */
class DeliverPushJob implements ShouldQueue
{
    use Dispatchable;
    use InteractsWithQueue;
    use Queueable;
    use SerializesModels;

    public int $tries = 3;

    /** @var list<int> */
    public array $backoff = [10, 30, 60];

    public int $timeout = 15;

    public bool $deleteWhenMissingModels = true;

    /**
     * @param  array<string, mixed>  $data
     */
    public function __construct(
        public User $user,
        public string $title,
        public string $body,
        public array $data = [],
    ) {}

    public function handle(PushNotifierInterface $notifier): void
    {
        $notifier->send($this->user, $this->title, $this->body, $this->data);
    }
}
