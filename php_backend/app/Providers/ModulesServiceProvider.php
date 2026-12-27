<?php

declare(strict_types=1);

namespace App\Providers;

use App\Modules\Auth\AuthServiceProvider;
use App\Modules\Billing\BillingServiceProvider;
use App\Modules\Catalog\CatalogServiceProvider;
use App\Modules\Chat\ChatServiceProvider;
use App\Modules\Notifications\NotificationsServiceProvider;
use App\Modules\Orders\OrdersServiceProvider;
use App\Modules\Reviews\ReviewsServiceProvider;
use App\Modules\Specialist\SpecialistServiceProvider;
use App\Modules\Verification\VerificationServiceProvider;
use Illuminate\Support\ServiceProvider;

/**
 * Центральный регистратор доменных модулей (модульный монолит).
 * Каждый модуль регистрирует свои биндинги и маршруты в собственном провайдере.
 */
class ModulesServiceProvider extends ServiceProvider
{
    /** @var array<int, class-string<ServiceProvider>> */
    private const MODULES = [
        AuthServiceProvider::class,
        CatalogServiceProvider::class,
        SpecialistServiceProvider::class,
        VerificationServiceProvider::class,
        OrdersServiceProvider::class,
        BillingServiceProvider::class,
        ChatServiceProvider::class,
        ReviewsServiceProvider::class,
        // Последним: при удалении аккаунта другие модули ещё пишут в ленту.
        NotificationsServiceProvider::class,
    ];

    public function register(): void
    {
        foreach (self::MODULES as $provider) {
            $this->app->register($provider);
        }
    }
}
