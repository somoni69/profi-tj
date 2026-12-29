<?php

declare(strict_types=1);

namespace App\Modules\Specialist;

use App\Modules\Auth\Events\AccountDeleted;
use App\Modules\Auth\Events\PublicProfileChanged;
use App\Modules\Auth\Events\SpecialistActivated;
use App\Modules\Reviews\Events\SpecialistRatingUpdated;
use App\Modules\Specialist\Contracts\SpecialistDirectory;
use App\Modules\Specialist\Listeners\AnonymizeSpecialistOnAccountDeleted;
use App\Modules\Specialist\Listeners\ApplySpecialistRating;
use App\Modules\Specialist\Listeners\CreateSpecialistProfile;
use App\Modules\Specialist\Listeners\RequeueDeclinedProfile;
use App\Modules\Specialist\Services\EloquentSpecialistDirectory;
use Illuminate\Cache\RateLimiting\Limit;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Event;
use Illuminate\Support\Facades\RateLimiter;
use Illuminate\Support\Facades\Route;
use Illuminate\Support\ServiceProvider;

/**
 * Скелет провайдера модуля Specialist (wave-1, агент A).
 *
 * Владелец модуля (wave-2) добавляет биндинги своих контрактов в register()
 * и маршруты в routes/api.php. Маршруты грузятся с префиксом api/v1
 * и middleware 'api'; auth:sanctum навешивается внутри routes/api.php.
 */
class SpecialistServiceProvider extends ServiceProvider
{
    public function register(): void
    {
        $this->app->bind(SpecialistDirectory::class, EloquentSpecialistDirectory::class);
    }

    public function boot(): void
    {
        Event::listen(SpecialistActivated::class, CreateSpecialistProfile::class);
        Event::listen(PublicProfileChanged::class, RequeueDeclinedProfile::class);
        Event::listen(SpecialistRatingUpdated::class, ApplySpecialistRating::class);
        Event::listen(AccountDeleted::class, AnonymizeSpecialistOnAccountDeleted::class);

        // Загрузка портфолио — до 10 фото по 5 МБ за запрос. Свой потолок:
        // общий лимит API (60/мин) допускал бы сотни мегабайт в хранилище на аккаунт.
        RateLimiter::for('portfolio-upload', fn (Request $request): Limit => Limit::perMinute(
            (int) config('profi.rate_limits.portfolio_upload_per_minute', 10)
        )->by($request->user()?->id ?: $request->ip()));

        RateLimiter::for('specialist-socials', fn (Request $request): Limit => Limit::perMinute(20)
            ->by($request->user()?->id ?: $request->ip()));

        Route::middleware('api')
            ->prefix('api/v1')
            ->group(__DIR__.'/routes/api.php');
    }
}
