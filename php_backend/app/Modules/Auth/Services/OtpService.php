<?php

declare(strict_types=1);

namespace App\Modules\Auth\Services;

use App\Modules\Auth\Contracts\OtpSenderInterface;
use App\Modules\Auth\DTOs\OtpSendResult;
use App\Modules\Auth\Exceptions\OtpRateLimitException;
use App\Modules\Auth\Exceptions\OtpUnavailableException;
use App\Modules\Auth\Jobs\SendOtpJob;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\Log;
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
 * ("otp:daily", аудит M10), 100/сут на IP ("otp:ip-daily", аудит B-H2 —
 * защита от пампинга SMS/Telegram по чужим номерам с одного адреса) и общий
 * потолок сервиса ("otp:global-daily") — предел счёта за шлюз.
 */
class OtpService
{
    public const MAX_VERIFY_ATTEMPTS = 5;

    /** Окно суточного лимита отправки (номер/IP). */
    private const DAY_SECONDS = 86400;

    /** Общий на весь сервис суточный счётчик отправок. */
    private const GLOBAL_DAILY_KEY = 'otp:global-daily';

    public function __construct(
        private readonly OtpSenderInterface $sender,
        private readonly OsonSmsSender $sms,
    ) {}

    public function send(string $phone, string $ip): OtpSendResult
    {
        // Ни одного канала: код не уйдёт точно. Говорим об этом сразу и не
        // тратим лимиты номера.
        if (! $this->sender->isConfigured() && ! $this->sms->isConfigured()) {
            $this->failUnavailable('не заданы ключи Telegram Gateway и OsonSMS');
        }

        $resendSeconds = (int) config('profi.otp.resend_seconds', 60);
        $dailyLimit = (int) config('profi.otp.daily_limit', 5);
        $ipDailyLimit = (int) config('profi.otp.ip_daily_limit', 100);
        $ttl = (int) config('profi.otp.ttl', 300);

        $resendKey = "otp:resend:{$phone}:{$ip}";
        // Дневной лимит — по НОМЕРУ (аудит M10): номер определяет расход
        // SMS/сообщений, а IP один на многих (NAT, CGNAT) и в общем случае
        // не годится как мера стоимости.
        $dailyKey = "otp:daily:{$phone}";
        // Дневной лимит — по IP (аудит B-H2): с одного адреса нельзя слать
        // коды по тысячам чужих номеров (счёт за шлюз + рассылка кодов).
        $ipDailyKey = "otp:ip-daily:{$ip}";

        $this->reserve([
            $resendKey => [1, $resendSeconds],
            $dailyKey => [$dailyLimit, self::DAY_SECONDS],
            $ipDailyKey => [$ipDailyLimit, self::DAY_SECONDS],
            self::GLOBAL_DAILY_KEY => [(int) config('profi.otp.global_daily_limit', 2000), self::DAY_SECONDS],
        ]);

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
            if (! $this->sms->isConfigured()) {
                // Код никто не получил: суточные лимиты возвращаем, паузу
                // между попытками оставляем.
                Cache::forget($this->cacheKey($phone));
                $this->release([$dailyKey, $ipDailyKey, self::GLOBAL_DAILY_KEY]);
                $this->failUnavailable('Telegram Gateway не принял код, OsonSMS не настроен');
            }

            // Telegram недоступен — fallback OsonSMS в фоновой очереди.
            SendOtpJob::dispatch($phone, $code);
            $channel = 'sms';
        }

        return new OtpSendResult($channel, $ttl, $resendSeconds);
    }

    /**
     * Занять место во всех лимитах ДО отправки. Проверки мало: параллельные
     * запросы читают одно и то же значение счётчика и проходят все разом.
     * hit() атомарен (INCR в Redis), поэтому лишний запрос видит своё
     * превышение и возвращает занятое.
     *
     * @param  array<string, array{0: int, 1: int}>  $limits  ключ → [максимум, окно в секундах]
     */
    private function reserve(array $limits): void
    {
        foreach ($limits as $key => [$max, $decay]) {
            if (RateLimiter::tooManyAttempts($key, $max)) {
                $this->failRateLimited($key);
            }
        }

        $taken = [];

        foreach ($limits as $key => [$max, $decay]) {
            $taken[] = $key;

            if (RateLimiter::hit($key, $decay) > $max) {
                $this->release($taken);
                $this->failRateLimited($key);
            }
        }
    }

    /**
     * @param  list<string>  $keys
     */
    private function release(array $keys): void
    {
        foreach ($keys as $key) {
            RateLimiter::decrement($key, self::DAY_SECONDS);
        }
    }

    private function failRateLimited(string $key): never
    {
        if ($key === self::GLOBAL_DAILY_KEY) {
            Log::critical('[Auth] Исчерпан общий суточный лимит отправки кодов');
        }

        throw new OtpRateLimitException(RateLimiter::availableIn($key));
    }

    private function failUnavailable(string $reason): never
    {
        Log::critical('[Auth] Код входа отправить нечем', ['reason' => $reason]);

        throw new OtpUnavailableException;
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
