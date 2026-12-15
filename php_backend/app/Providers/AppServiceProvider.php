<?php

declare(strict_types=1);

namespace App\Providers;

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

        // Глобальный лимит API (аудит B-H6). Лимит 'api' вешается на всю
        // группу 'api' в bootstrap/app.php ($middleware->throttleApi()).
        // Свой лимитер (а не дефолтный из RouteServiceProvider — его в Laravel 12
        // больше нет): имя 'api' должно быть зарегистрировано, иначе
        // throttle- middleware бросит MissingRateLimiterException.
        //
        // Значение читается из конфига В МОМЕНТ ЗАПРОСА (внутри замыкания),
        // поэтому лимит настраивается без правки кода и без перезапуска
        // приложения, а в тестах поднимается через phpunit.xml.
        RateLimiter::for('api', fn (Request $request): Limit => Limit::perMinute(
            (int) config('profi.rate_limits.api_per_minute', 60)
        )->by($request->user('sanctum')?->id ?: $request->ip()));
    }
}
