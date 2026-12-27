<?php

declare(strict_types=1);

namespace App\Modules\Auth\Jobs;

use App\Modules\Auth\Services\OsonSmsSender;
use App\Support\Queue\QueueName;
use Illuminate\Bus\Queueable;
use Illuminate\Contracts\Queue\ShouldBeEncrypted;
use Illuminate\Contracts\Queue\ShouldQueue;
use Illuminate\Foundation\Bus\Dispatchable;
use Illuminate\Queue\InteractsWithQueue;
use Illuminate\Queue\SerializesModels;
use Illuminate\Support\Facades\Log;

/**
 * Fallback-доставка OTP через OsonSMS, когда Telegram Gateway недоступен.
 * Ставится в очередь из OtpService (sync-драйвер в тестах).
 * Шифруется: иначе код и номер лежат открытым текстом в Redis и failed_jobs.
 */
class SendOtpJob implements ShouldBeEncrypted, ShouldQueue
{
    use Dispatchable;
    use InteractsWithQueue;
    use Queueable;
    use SerializesModels;

    public int $tries = 3;

    /** @var list<int> */
    public array $backoff = [10, 30];

    public function __construct(
        public string $phone,
        public string $code,
    ) {
        $this->onQueue(QueueName::HIGH);
    }

    public function handle(OsonSmsSender $sender): void
    {
        $result = $sender->send($this->phone, $this->code);

        if (! $result->success) {
            Log::warning('[Auth] OsonSMS fallback не доставил OTP', [
                'phone_tail' => substr($this->phone, -4),
            ]);

            // Бросаем, чтобы $tries реально ретраил (аудит M12): иначе API
            // уже отчитался «SMS отправлено», а код не доставлен.
            throw new \RuntimeException('OsonSMS fallback не доставил OTP.');
        }
    }
}
