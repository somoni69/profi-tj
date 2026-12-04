<?php

declare(strict_types=1);

namespace App\Modules\Specialist;

use App\Modules\Auth\Events\AccountDeleted;
use App\Modules\Auth\Events\SpecialistActivated;
use App\Modules\Reviews\Events\SpecialistRatingUpdated;
use App\Modules\Specialist\Contracts\SpecialistDirectory;
use App\Modules\Specialist\Listeners\AnonymizeSpecialistOnAccountDeleted;
use App\Modules\Specialist\Listeners\ApplySpecialistRating;
use App\Modules\Specialist\Listeners\CreateSpecialistProfile;
use App\Modules\Specialist\Listeners\UpdateBadgeOnVerification;
use App\Modules\Specialist\Services\EloquentSpecialistDirectory;
use App\Modules\Verification\Events\VerificationApproved;
use App\Modules\Verification\Events\VerificationRevoked;
use Illuminate\Support\Facades\Event;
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
        Event::listen(VerificationApproved::class, UpdateBadgeOnVerification::class);
        Event::listen(VerificationRevoked::class, UpdateBadgeOnVerification::class);
        Event::listen(SpecialistActivated::class, CreateSpecialistProfile::class);
        Event::listen(SpecialistRatingUpdated::class, ApplySpecialistRating::class);
        Event::listen(AccountDeleted::class, AnonymizeSpecialistOnAccountDeleted::class);

        Route::middleware('api')
            ->prefix('api/v1')
            ->group(__DIR__.'/routes/api.php');
    }
}
