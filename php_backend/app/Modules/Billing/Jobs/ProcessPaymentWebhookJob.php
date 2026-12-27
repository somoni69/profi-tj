<?php

declare(strict_types=1);

namespace App\Modules\Billing\Jobs;

use App\Modules\Billing\Services\PaymentService;
use App\Support\Queue\QueueName;
use Illuminate\Bus\Queueable;
use Illuminate\Contracts\Queue\ShouldQueue;
use Illuminate\Foundation\Bus\Dispatchable;
use Illuminate\Queue\InteractsWithQueue;
use Illuminate\Queue\SerializesModels;
use Illuminate\Support\Facades\Log;
use Throwable;

/**
 * Зачисление по уже проверенному и сохранённому вебхуку.
 * Повтор job безопасен: creditTopup и статус инвойса идемпотентны.
 */
class ProcessPaymentWebhookJob implements ShouldQueue
{
    use Dispatchable;
    use InteractsWithQueue;
    use Queueable;
    use SerializesModels;

    public int $tries = 5;

    /** @var list<int> */
    public array $backoff = [10, 30, 60, 120];

    public int $timeout = 30;

    public function __construct(public string $eventId)
    {
        $this->onQueue(QueueName::HIGH);
    }

    public function handle(PaymentService $payments): void
    {
        $payments->applyStoredWebhook($this->eventId);
    }

    public function failed(Throwable $e): void
    {
        Log::error('payment.webhook_job_failed', [
            'event_id' => $this->eventId,
            'exception' => $e::class,
        ]);
    }
}
