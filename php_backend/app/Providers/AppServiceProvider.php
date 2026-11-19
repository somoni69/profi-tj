<?php

declare(strict_types=1);

namespace App\Providers;

use App\Modules\Auth\Models\User;
use App\Modules\Orders\Models\Order;
use App\Modules\Reviews\Models\Review;
use Illuminate\Database\Eloquent\Relations\Relation;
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
    }
}