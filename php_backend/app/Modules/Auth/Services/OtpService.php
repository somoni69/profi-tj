<?php

declare(strict_types=1);

namespace App\Modules\Auth\Services;

use App\Modules\Auth\Contracts\OtpSenderInterface;
use App\Modules\Auth\DTOs\OtpSendResult;
use App\Modules\Auth\Exceptions\OtpRateLimitException;
use App\Modules\Auth\Jobs\SendOtpJob;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\RateLimiter;
use Illuminate\Validation\ValidationException;

/**
 * Генерация, хранение и проверка OTP + rate limiting (cache-драйвер).
 *
 * Хранение: Cache::put("otp:{phone}", {hash, expires_at}, ttl).
 * Попытки ввода: атомарный счётчик RateLimiter "otp:verify:{phone}".
 * Каскад доставки: OtpSenderInterface (Telegram в prod, Log в local/testing);
 * при неудаче — SendOtpJob → OsonSMS в очереди.
 *
 * Лимиты отправки: 1/60с на номер+IP ("otp:resend"), 5/сут на номер
 * ("otp:daily", аудит M10) и 20/сут на IP ("otp:ip-daily", аудит B-H2 —
 * защита от пампинга SMS/Telegram по чужим номерам с одного адреса).
 */
class OtpService
{
    public const MAX_VERIFY_ATTEMPTS = 5;

    /** Окно суточного лимита отправки (номер/IP). */
    private const DAY_SECONDS = 86400;

    public function __construct(private readonly OtpSenderInterface $sender) {}

    public function send(string $phone, string $ip): OtpSendResult
    {
        $resendSeconds = (int) config('profi.otp.resend_seconds', 60);
        $dailyLimit = (int) config('profi.otp.daily_limit', 5);
        $ipDailyLimit = (int) config('profi.otp.ip_daily_limit', 20);
        $ttl = (int) config('profi.otp.ttl', 300);

        $resendKey = "otp:resend:{$phone}:{$ip}";
        // Дневной лимит — по НОМЕРУ (аудит M10): номер определяет расход
        // SMS/сообщений, а IP один на многих (NAT, CGNAT) и в общем случае
        // не годится как мера стоимости.
        $dailyKey = "otp:daily:{$phone}";
        // Дневной лимит — по IP (аудит B-H2): с одного адреса нельзя слать
        // коды по тысячам чужих номеров (счёт за шлюз + рассылка кодов).
        $ipDailyKey = "otp:ip-daily:{$ip}";

        if (RateLimiter::tooManyAttempts($resendKey, 1)) {
            throw new OtpRateLimitException(RateLimiter::availableIn($resendKey));
        }

        if (RateLimiter::tooManyAttempts($dailyKey, $dailyLimit)) {
            throw new OtpRateLimitException(RateLimiter::availableIn($dailyKey));
        }

        if (RateLimiter::tooManyAttempts($ipDailyKey, $ipDailyLimit)) {
            throw new OtpRateLimitException(RateLimiter::availableIn($ipDailyKey));
        }

        $code = $this->generateCode();

        // Счётчик попыток живёт отдельным ключом (otp:verify:{phone}) и переживает
        // повторную отправку (аудит M9): 5 попыток на номер, а не на каждый код.
        Cache::put($this->cacheKey($phone), [
            'hash' => hash('sha256', $code),
            'expires_at' => now()->addSeconds($ttl)->getTimestamp(),
        ], $ttl);

        $delivery = $this->sender->send($phone, $code);
        $channel = $delivery->channel;

        if (! $delivery->success) {
            // Telegram недоступен — fallback OsonSMS в фоновой очереди.
            SendOtpJob::dispatch($phone, $code);
            $channel = 'sms';
        }

        RateLimiter::hit($resendKey, $resendSeconds);
        RateLimiter::hit($dailyKey, self::DAY_SECONDS);
        RateLimiter::hit($ipDailyKey, self::DAY_SECONDS);

        return new OtpSendResult($channel, $ttl, $resendSeconds);
    }

    /**
     * Проверяет код. Бросает ValidationException (422) при неверном/истёкшем
     * коде и OtpRateLimitException (429) при исчерпании попыток.
     */
    public function verify(string $phone, string $code): void
    {
        $key = $this->cacheKey($phone);
        $entry = Cache::get($key);

        if (! is_array($entry) || ! isset($entry['hash'])) {
            throw ValidationException::withMessages([
                'code' => 'Код не найден или истёк. Запросите новый.',
            ]);
        }

        // Явная проверка срока (аудит L15): не полагаемся только на TTL кэша.
        if (now()->getTimestamp() > (int) ($entry['expires_at'] ?? 0)) {
            Cache::forget($key);

            throw ValidationException::withMessages([
                'code' => 'Код не найден или истёк. Запросите новый.',
            ]);
        }

        // Инкремент до проверки: RateLimiter::hit атомарен на Redis (INCR),
        // поэтому параллельные запросы не читают одно и то же значение счётчика
        // и не обходят лимит перебора волнами.
        $attemptsKey = $this->attemptsKey($phone);
        $attempts = RateLimiter::hit($attemptsKey, $this->remainingTtl($entry));

        if ($attempts > self::MAX_VERIFY_ATTEMPTS) {
            throw new OtpRateLimitException(RateLimiter::availableIn($attemptsKey));
        }

        if (! hash_equals($entry['hash'], hash('sha256', $code))) {
            throw ValidationException::withMessages([
                'code' => 'Неверный код подтверждения.',
            ]);
        }

        RateLimiter::clear($attemptsKey);
        Cache::forget($key);
    }

    public function generateCode(): string
    {
        $fixed = config('profi.otp.fixed_code');

        if (app()->environment(['local', 'testing']) && filled($fixed)) {
            return (string) $fixed;
        }

        return str_pad((string) random_int(0, 9999), 4, '0', STR_PAD_LEFT);
    }

    private function cacheKey(string $phone): string
    {
        return "otp:{$phone}";
    }

    private function attemptsKey(string $phone): string
    {
        return "otp:verify:{$phone}";
    }

    private function remainingTtl(array $entry): int
    {
        $expiresAt = (int) ($entry['expires_at'] ?? now()->getTimestamp());

        return max(1, $expiresAt - now()->getTimestamp());
    }
}
