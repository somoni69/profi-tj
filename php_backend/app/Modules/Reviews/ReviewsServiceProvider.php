<?php

declare(strict_types=1);

namespace App\Modules\Reviews;

use App\Modules\Auth\Events\AccountDeleted;
use App\Modules\Reviews\Contracts\ReviewFeed;
use App\Modules\Reviews\Events\ReviewCreated;
use App\Modules\Reviews\Services\EloquentReviewFeed;
use App\Modules\Reviews\Jobs\RecalculateSpecialistRating;
use App\Modules\Reviews\Listeners\AnonymizeReviewsOnAccountDeleted;
use Illuminate\Cache\RateLimiting\Limit;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Event;
use Illuminate\Support\Facades\RateLimiter;
use Illuminate\Support\Facades\Route;
use Illuminate\Support\ServiceProvider;

/**
 * Провайдер модуля Reviews (отзывы, рейтинг, UGC-жалобы).
 *
 * Маршруты грузятся с префиксом api/v1 и middleware 'api';
 * auth:sanctum навешивается внутри routes/api.php.
 */
class ReviewsServiceProvider extends ServiceProvider
{
    public function register(): void
    {
        $this->app->singleton(Services\ReviewService::class);
        $this->app->bind(ReviewFeed::class, EloquentReviewFeed::class);
    }

    public function boot(): void
    {
        // ReviewCreated → job пересчёта rating_avg/reviews_count мастера.
        Event::listen(ReviewCreated::class, RecalculateSpecialistRating::class);

        Event::listen(AccountDeleted::class, AnonymizeReviewsOnAccountDeleted::class);

        RateLimiter::for('reports', fn (Request $request): Limit => Limit::perDay(10)->by($request->ip()));

        Route::middleware('api')
            ->prefix('api/v1')
            ->group(__DIR__.'/routes/api.php');
    }
}
