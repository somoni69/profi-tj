<?php

declare(strict_types=1);

namespace App\Modules\Auth\Services;

use App\Modules\Auth\Contracts\OtpSenderInterface;
use App\Modules\Auth\DTOs\OtpDeliveryResult;
use Illuminate\Support\Facades\Log;

/**
 * Отправка-заглушка для local/testing: реальная доставка НЕ идёт,
 * код фиксируется в логе (config('profi.otp.fixed_code')).
 */
class LogOtpSender implements OtpSenderInterface
{
    public function isConfigured(): bool
    {
        return true;
    }

    public function send(string $phone, string $code): OtpDeliveryResult
    {
        Log::info('[Auth] OTP (local/testing, реальная отправка отключена)', [
            'phone' => $phone,
            'code' => $code,
        ]);

        return new OtpDeliveryResult('telegram', true);
    }
}
