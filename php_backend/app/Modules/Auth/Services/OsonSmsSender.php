<?php

declare(strict_types=1);

namespace App\Modules\Auth\Services;

use App\Modules\Auth\Contracts\OtpSenderInterface;
use App\Modules\Auth\DTOs\OtpDeliveryResult;
use Illuminate\Support\Facades\Http;
use Throwable;

/**
 * Fallback-канал: локальный шлюз OsonSMS (api.osonsms.com/sendsms_v1.php).
 * Вызывается из SendOtpJob в очереди. Подпись запроса — sha256 по параметрам.
 */
class OsonSmsSender implements OtpSenderInterface
{
    private const ENDPOINT = 'https://api.osonsms.com/sendsms_v1.php';

    public function isConfigured(): bool
    {
        return filled(config('profi.otp.osonsms.login')) && filled(config('profi.otp.osonsms.password'));
    }

    public function send(string $phone, string $code): OtpDeliveryResult
    {
        $login = config('profi.otp.osonsms.login');
        $password = config('profi.otp.osonsms.password');
        $sender = (string) config('profi.otp.osonsms.sender', 'ProfiTJ');

        if (! $this->isConfigured()) {
            return new OtpDeliveryResult('sms', false);
        }

        $t = (string) now()->getTimestamp();
        $phoneNumber = ltrim($phone, '+');
        $msg = "Profi TJ. Kod podtverjdeniya: {$code}";
        $hash = hash('sha256', implode(';', [$t, $login, $sender, $phoneNumber, $msg, $password]));

        try {
            // POST-форма (аудит L10): логин и код не попадают в query-строку
            // и access-логи шлюза.
            $response = Http::timeout(10)->asForm()->post(self::ENDPOINT, [
                'from' => $sender,
                'login' => $login,
                't' => $t,
                'phone_number' => $phoneNumber,
                'msg' => $msg,
                'hash' => $hash,
            ]);

            $ok = $response->successful() && blank($response->json('error'));

            return new OtpDeliveryResult('sms', $ok);
        } catch (Throwable) {
            return new OtpDeliveryResult('sms', false);
        }
    }
}
