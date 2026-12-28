<?php

declare(strict_types=1);

namespace App\Modules\Auth\Services;

use App\Modules\Auth\Contracts\OtpSenderInterface;
use App\Modules\Auth\DTOs\OtpDeliveryResult;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Log;
use Throwable;

/**
 * Основной канал: Telegram Gateway API (sendVerificationMessage).
 * При отсутствии токена или любой неудаче возвращает success=false —
 * OtpService ставит SendOtpJob (fallback OsonSMS) в очередь.
 */
class TelegramGatewaySender implements OtpSenderInterface
{
    private const ENDPOINT = 'https://gatewayapi.telegram.org/sendVerificationMessage';

    public function isConfigured(): bool
    {
        return filled(config('profi.otp.telegram_gateway.token'));
    }

    public function send(string $phone, string $code): OtpDeliveryResult
    {
        $token = config('profi.otp.telegram_gateway.token');

        if (! $this->isConfigured()) {
            return new OtpDeliveryResult('sms', false);
        }

        try {
            $response = Http::withToken((string) $token)
                ->acceptJson()
                // Вход ждёт этот ответ: шлюз молчит — быстрее уйти на SMS.
                ->connectTimeout(2)
                ->timeout(4)
                ->post(self::ENDPOINT, [
                    // Gateway ждёт E.164, то есть с «+».
                    'phone_number' => $phone,
                    'code' => $code,
                    'code_length' => mb_strlen($code),
                    'ttl' => (int) config('profi.otp.ttl', 300),
                ]);

            $ok = $response->successful() && $response->json('ok') === true;

            if (! $ok) {
                // Без причины отказ шлюза (нет баланса, неверный токен) не отличить
                // от неподключённого Telegram. Номер и код в лог не пишем.
                Log::warning('[Auth] Telegram Gateway не принял код', [
                    'status' => $response->status(),
                    'error' => $response->json('error'),
                ]);
            }

            return new OtpDeliveryResult($ok ? 'telegram' : 'sms', $ok);
        } catch (Throwable $e) {
            Log::warning('[Auth] Telegram Gateway недоступен', ['exception' => $e::class]);

            return new OtpDeliveryResult('sms', false);
        }
    }
}
