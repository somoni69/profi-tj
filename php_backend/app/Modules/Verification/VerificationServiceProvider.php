<?php

declare(strict_types=1);

namespace App\Modules\Verification;

use App\Modules\Auth\Events\AccountDeleted;
use App\Modules\Verification\Listeners\DeleteKycPhotosOnAccountDeleted;
use Illuminate\Support\Facades\Event;
use Illuminate\Support\Facades\Route;
use Illuminate\Support\ServiceProvider;

/**
 * Провайдер модуля Verification (KYC паспорта, private_kyc).
 *
 * Маршруты грузятся с префиксом api/v1 и middleware 'api';
 * auth:sanctum навешивается внутри routes/api.php.
 */
class VerificationServiceProvider extends ServiceProvider
{
    public function register(): void
    {
        $this->app->singleton(Services\PassportVerificationService::class);
    }

    public function boot(): void
    {
        // Удаление аккаунта (Auth, агент B) → удалить KYC-фото и обезличить запись.
        // Имя события строкой: класс AccountDeleted появляется в модуле Auth (B),
        // регистрация слушателя не требует его наличия на этапе boot.
        Event::listen(
            AccountDeleted::class,
            DeleteKycPhotosOnAccountDeleted::class,
        );

        Route::middleware('api')
            ->prefix('api/v1')
            ->group(__DIR__.'/routes/api.php');
    }
}
