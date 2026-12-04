<?php

declare(strict_types=1);

namespace App\Modules\Auth;

use App\Modules\Auth\Contracts\OtpSenderInterface;
use App\Modules\Auth\Services\LogOtpSender;
use App\Modules\Auth\Services\TelegramGatewaySender;
use Illuminate\Cache\RateLimiting\Limit;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\RateLimiter;
use Illuminate\Support\Facades\Route;
use Illuminate\Support\ServiceProvider;

/**
 * Скелет провайдера модуля Auth (wave-1, агент A).
 *
 * Владелец модуля (wave-2) добавляет биндинги своих контрактов в register()
 * и маршруты в routes/api.php. Маршруты грузятся с префиксом api/v1
 * и middleware 'api'; auth:sanctum навешивается внутри routes/api.php.
 */
class AuthServiceProvider extends ServiceProvider
{
    public function register(): void
    {
        // Каскад OTP: в local/testing реальная отправка отключена (LogOtpSender,
        // фиксированный код); в остальных окружениях основной канал — Telegram
        // Gateway, fallback OsonSMS через SendOtpJob (см. OtpService).
        $this->app->bind(OtpSenderInterface::class, function ($app) {
            return $app->environment(['local', 'testing'])
                ? $app->make(LogOtpSender::class)
                : $app->make(TelegramGatewaySender::class);
        });
    }

    public function boot(): void
    {
        // verify-otp — публичный эндпоинт: помимо счётчика попыток на номер
        // ограничиваем частоту запросов с одного IP.
        RateLimiter::for('otp-verify', fn (Request $request): Limit => Limit::perMinute(30)->by($request->ip()));

        // send-otp — публичный эндпоинт: частота запросов с одного IP
        // (аудит B-H2). Счёт по IP, а не по номеру: с одного адреса иначе
        // можно слать коды по тысячам чужих номеров.
        RateLimiter::for('otp-send', fn (Request $request): Limit => Limit::perMinute((int) config('profi.rate_limits.otp_send_per_minute', 5))->by($request->ip()));

        // PATCH /auth/* (смена активной роли, локали, fcm-токен) — аудит B-L7:
        // эндпоинты обновления профиля были без лимита, смена роли
        // переключалась без ограничения частоты. Счёт по пользователю
        // (id), для гостя — по IP. Guard указываем явно (sanctum): на момент
        // throttle middleware дефолтный guard ещё не переключён на sanctum,
        // и request->user() вернул бы null (счёт шёл бы по IP).
        // Значение — config/profi.php rate_limits.auth_update_per_minute
        // (env AUTH_UPDATE_RATE_LIMIT), дефолт 20/мин задан здесь
        // (config/profi.php не правим).
        RateLimiter::for('auth-update', fn (Request $request): Limit => Limit::perMinute((int) config('profi.rate_limits.auth_update_per_minute', 20))
            ->by($request->user('sanctum')?->getAuthIdentifier() ?: $request->ip()));

        Route::middleware('api')
            ->prefix('api/v1')
            ->group(__DIR__.'/routes/api.php');
    }
}
