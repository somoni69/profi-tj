<?php

declare(strict_types=1);

namespace App\Modules\Auth\Services;

use App\Modules\Auth\Contracts\OtpSenderInterface;
use App\Modules\Auth\DTOs\OtpDeliveryResult;
use Illuminate\Support\Facades\Http;
use Throwable;

/**
 * Основной канал: Telegram Gateway API (sendVerificationMessage).
 * При отсутствии токена или любой неудаче возвращает success=false —
 * OtpService ставит SendOtpJob (fallback OsonSMS) в очередь.
 */
class TelegramGatewaySender implements OtpSenderInterface
{
    private const ENDPOINT = 'https://gatewayapi.telegram.org/sendVerificationMessage';

    public function send(string $phone, string $code): OtpDeliveryResult
    {
        $token = config('profi.otp.telegram_gateway.token');

        if (blank($token)) {
            return new OtpDeliveryResult('sms', false);
        }

        try {
            $response = Http::withToken((string) $token)
                ->acceptJson()
                ->timeout(10)
                ->post(self::ENDPOINT, [
                    'phone_number' => ltrim($phone, '+'),
                    'code' => $code,
                    'code_length' => mb_strlen($code),
                    'ttl' => (int) config('profi.otp.ttl', 300),
                ]);

            $ok = $response->successful() && $response->json('ok') === true;

            return new OtpDeliveryResult($ok ? 'telegram' : 'sms', $ok);
        } catch (Throwable) {
            return new OtpDeliveryResult('sms', false);
        }
    }
}
