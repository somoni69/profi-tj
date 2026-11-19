<?php

declare(strict_types=1);

namespace App\Modules\Auth\Jobs;

use App\Modules\Auth\Services\OsonSmsSender;
use Illuminate\Bus\Queueable;
use Illuminate\Contracts\Queue\ShouldQueue;
use Illuminate\Foundation\Bus\Dispatchable;
use Illuminate\Queue\InteractsWithQueue;
use Illuminate\Queue\SerializesModels;
use Illuminate\Support\Facades\Log;

/**
 * Fallback-доставка OTP через OsonSMS, когда Telegram Gateway недоступен.
 * Ставится в очередь из OtpService (sync-драйвер в тестах).
 */
class SendOtpJob implements ShouldQueue
{
    use Dispatchable;
    use InteractsWithQueue;
    use Queueable;
    use SerializesModels;

    public int $tries = 3;

    public function __construct(
        public string $phone,
        public string $code,
    ) {}

    public function handle(OsonSmsSender $sender): void
    {
        $result = $sender->send($this->phone, $this->code);

        if (! $result->success) {
            Log::warning('[Auth] OsonSMS fallback не доставил OTP', ['phone' => $this->phone]);
        }
    }
}