<?php

declare(strict_types=1);

namespace App\Modules\Specialist;

use App\Modules\Specialist\Listeners\UpdateBadgeOnVerification;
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
        // Пусто: wave-2 добавит биндинги контрактов модуля, например:
        // $this->app->bind(Contracts\SomeInterface::class, Services\SomeService::class);
    }

    public function boot(): void
    {
        Event::listen(VerificationApproved::class, UpdateBadgeOnVerification::class);
        Event::listen(VerificationRevoked::class, UpdateBadgeOnVerification::class);

        Route::middleware('api')
            ->prefix('api/v1')
            ->group(__DIR__.'/routes/api.php');
    }
}
