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
 * Хранение: Cache::put("otp:{phone}", {hash, attempts, expires_at}, ttl).
 * Каскад доставки: OtpSenderInterface (Telegram в prod, Log в local/testing);
 * при неудаче — SendOtpJob → OsonSMS в очереди.
 */
class OtpService
{
    public const MAX_VERIFY_ATTEMPTS = 5;

    public function __construct(private readonly OtpSenderInterface $sender) {}

    public function send(string $phone, string $ip): OtpSendResult
    {
        $resendSeconds = (int) config('profi.otp.resend_seconds', 60);
        $dailyLimit = (int) config('profi.otp.daily_limit', 5);
        $ttl = (int) config('profi.otp.ttl', 300);

        $resendKey = "otp:resend:{$phone}:{$ip}";
        // Дневной лимит — по НОМЕРУ (аудит M10): за прокси IP управляем
        // клиентом (X-Forwarded-For), лимит по IP обходился бы спуфингом.
        $dailyKey = "otp:daily:{$phone}";

        if (RateLimiter::tooManyAttempts($resendKey, 1)) {
            throw new OtpRateLimitException(RateLimiter::availableIn($resendKey));
        }

        if (RateLimiter::tooManyAttempts($dailyKey, $dailyLimit)) {
            throw new OtpRateLimitException(RateLimiter::availableIn($dailyKey));
        }

        $code = $this->generateCode();

        // Счётчик попыток переживает повторную отправку (аудит M9):
        // 5 попыток на номер, а не 5 на каждый новый код.
        $existing = Cache::get($this->cacheKey($phone));
        $attempts = is_array($existing) ? (int) ($existing['attempts'] ?? 0) : 0;

        Cache::put($this->cacheKey($phone), [
            'hash' => hash('sha256', $code),
            'attempts' => $attempts,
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
        RateLimiter::hit($dailyKey, 86400);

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

        if (! is_array($entry) || ! isset($entry['hash'], $entry['attempts'])) {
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

        if ($entry['attempts'] >= self::MAX_VERIFY_ATTEMPTS) {
            throw new OtpRateLimitException($this->remainingTtl($entry));
        }

        if (! hash_equals($entry['hash'], hash('sha256', $code))) {
            $entry['attempts']++;
            Cache::put($key, $entry, $this->remainingTtl($entry));

            throw ValidationException::withMessages([
                'code' => 'Неверный код подтверждения.',
            ]);
        }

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

    private function remainingTtl(array $entry): int
    {
        $expiresAt = (int) ($entry['expires_at'] ?? now()->getTimestamp());

        return max(1, $expiresAt - now()->getTimestamp());
    }
}