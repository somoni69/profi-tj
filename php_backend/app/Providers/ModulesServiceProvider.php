<?php

declare(strict_types=1);

namespace App\Providers;

use Illuminate\Support\ServiceProvider;

/**
 * Центральный регистратор доменных модулей (модульный монолит).
 * Каждый модуль регистрирует свои биндинги и маршруты в собственном провайдере.
 */
class ModulesServiceProvider extends ServiceProvider
{
    /** @var array<int, class-string<ServiceProvider>> */
    private const MODULES = [
        \App\Modules\Auth\AuthServiceProvider::class,
        \App\Modules\Catalog\CatalogServiceProvider::class,
        \App\Modules\Specialist\SpecialistServiceProvider::class,
        \App\Modules\Verification\VerificationServiceProvider::class,
        \App\Modules\Orders\OrdersServiceProvider::class,
        \App\Modules\Billing\BillingServiceProvider::class,
        \App\Modules\Chat\ChatServiceProvider::class,
        \App\Modules\Reviews\ReviewsServiceProvider::class,
    ];

    public function register(): void
    {
        foreach (self::MODULES as $provider) {
            $this->app->register($provider);
        }
    }
}