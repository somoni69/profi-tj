<?php

declare(strict_types=1);

namespace App\Providers;

use App\Http\Controllers\HealthController;
use App\Http\Controllers\MediaController;
use App\Http\Middleware\RequestId;
use App\Http\Middleware\SecurityHeaders;
use App\Http\Middleware\TrustedSiteClient;
use App\Modules\Auth\Models\User;
use App\Modules\Orders\Models\Order;
use App\Modules\Reviews\Models\Review;
use Illuminate\Cache\RateLimiting\Limit;
use Illuminate\Database\Eloquent\Relations\Relation;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\RateLimiter;
use Illuminate\Support\Facades\Route;
use Illuminate\Support\ServiceProvider;

class AppServiceProvider extends ServiceProvider
{
    public function register(): void
    {
        //
    }

    public function boot(): void
    {
        // Единый morph-map ядра: короткие типы для polymorphic-связей
        // (reports.reportable_type по API-контракту: user|order|review).
        Relation::enforceMorphMap([
            'user' => User::class,
            'order' => Order::class,
            'review' => Review::class,
        ]);

        Route::middleware('api')
            ->prefix('api/v1')
            ->group(base_path('routes/admin.php'));

        // Публичный health-эндпоинт: вне группы 'api' — без сессии и без
        // глобального лимита API (мониторинг не должен съедать квоту).
        // Laravel отдаёт свой /up (bootstrap/app.php → withRouting(health: '/up')) —
        // не дублируем его: /up проверяет «процесс отвечает», /health — зависимости.
        Route::get('/health', HealthController::class)
            ->middleware([RequestId::class, SecurityHeaders::class]);

        // Фото из закрытого бакета. Вне группы 'api': на странице их десятки,
        // общий лимит API они съедать не должны.
        Route::get('/media/{key}', MediaController::class)
            ->where('key', MediaController::KEY_PATTERN)
            ->middleware([RequestId::class, SecurityHeaders::class]);

        // Глобальный лимит API (аудит B-H6). Лимит 'api' вешается на всю
        // группу 'api' в bootstrap/app.php ($middleware->throttleApi()).
        // Свой лимитер (а не дефолтный из RouteServiceProvider — его в Laravel 12
        // больше нет): имя 'api' должно быть зарегистрировано, иначе
        // throttle- middleware бросит MissingRateLimiterException.
        //
        // Значение читается из конфига В МОМЕНТ ЗАПРОСА (внутри замыкания),
        // поэтому лимит настраивается без правки кода и без перезапуска
        // приложения, а в тестах поднимается через phpunit.xml.
        RateLimiter::for('api', function (Request $request): Limit {
            $userId = $request->user('sanctum')?->id;

            // Сервер сайта собирает страницы за всех гостей сразу: 60 запросов
            // в минуту на его адрес роняли бы сборку.
            if ($userId === null && $request->attributes->get(TrustedSiteClient::SERVER_ATTRIBUTE) === true) {
                return Limit::perMinute((int) config('profi.rate_limits.site_per_minute', 600))->by('site-server');
            }

            return Limit::perMinute((int) config('profi.rate_limits.api_per_minute', 60))
                ->by($userId ?: $request->ip());
        });
    }
}
