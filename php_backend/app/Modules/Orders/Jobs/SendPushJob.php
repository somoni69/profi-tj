<?php

declare(strict_types=1);

namespace App\Modules\Orders\Jobs;

use App\Modules\Auth\Models\User;
use App\Modules\Orders\Services\Push\PushDeliveryRegistry;
use App\Support\Contracts\PushNotifierInterface;
use Illuminate\Bus\Queueable;
use Illuminate\Contracts\Queue\ShouldQueue;
use Illuminate\Foundation\Bus\Dispatchable;
use Illuminate\Queue\InteractsWithQueue;
use Illuminate\Queue\SerializesModels;

/**
 * Отправка push через PushNotifierInterface (log в local/testing, FCM в проде).
 *
 * Очередь — обычная (default): личное уведомление («вас выбрали») не должно
 * ждать массовую рассылку. Рассылку о новом заказе MatchSpecialistsJob сам
 * отправляет в low.
 *
 * dedupeKey (необязательный) — ключ доставки в реестре push_deliveries.
 * С ним джоба не отправляет дубль: уже доставленный push (status = sent)
 * пропускается, а неуспешная отправка оставляет запись pending, чтобы
 * ретрай джобы отправил push снова. Без ключа поведение прежнее.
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

    /** Аккаунт удалили, пока push ждал очереди: слать некому, это не сбой. */
    public bool $deleteWhenMissingModels = true;

    /**
     * @param  array<string, mixed>  $data
     */
    public function __construct(
        public User $user,
        public string $title,
        public string $body,
        public array $data = [],
        public ?string $dedupeKey = null,
    ) {}

    public function handle(PushNotifierInterface $notifier, PushDeliveryRegistry $registry): void
    {
        if ($this->dedupeKey !== null) {
            $type = (string) ($this->data['type'] ?? 'unknown');

            if (! $registry->claim($this->dedupeKey, $this->user, $type)) {
                // Push по этому ключу уже доставлен — дубликат не отправляем.
                return;
            }
        }

        $notifier->send($this->user, $this->title, $this->body, $this->data);

        if ($this->dedupeKey !== null) {
            $registry->markSent($this->dedupeKey);
        }
    }
}
