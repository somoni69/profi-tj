<?php

declare(strict_types=1);

namespace App\Modules\Orders\Jobs;

use App\Modules\Auth\Models\User;
use App\Support\Contracts\PushNotifierInterface;
use Illuminate\Bus\Queueable;
use Illuminate\Contracts\Queue\ShouldQueue;
use Illuminate\Foundation\Bus\Dispatchable;
use Illuminate\Queue\InteractsWithQueue;
use Illuminate\Queue\SerializesModels;

/**
 * Отправка push через PushNotifierInterface (log в local/testing, FCM в проде).
 */
class SendPushJob implements ShouldQueue
{
    use Dispatchable;
    use InteractsWithQueue;
    use Queueable;
    use SerializesModels;

    public int $tries = 3;

    /** @var list<int> */
    public array $backoff = [10, 30, 60];

    public int $timeout = 15;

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
