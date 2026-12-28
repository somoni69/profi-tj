<?php

declare(strict_types=1);

namespace App\Modules\Reviews;

use App\Modules\Auth\Events\AccountDeleted;
use App\Modules\Reviews\Contracts\RatingAggregator;
use App\Modules\Reviews\Contracts\ReviewFeed;
use App\Modules\Reviews\Contracts\ReviewWriter;
use App\Modules\Reviews\Events\ReviewCreated;
use App\Modules\Reviews\Jobs\RecalculateSpecialistRating;
use App\Modules\Reviews\Listeners\AnonymizeReviewsOnAccountDeleted;
use App\Modules\Reviews\Services\EloquentReviewFeed;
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
        $this->app->bind(ReviewWriter::class, Services\ReviewService::class);
        $this->app->bind(ReviewFeed::class, EloquentReviewFeed::class);
        $this->app->bind(RatingAggregator::class, Services\EloquentRatingAggregator::class);
    }

    public function boot(): void
    {
        // ReviewCreated → job пересчёта rating_avg/reviews_count мастера.
        Event::listen(ReviewCreated::class, RecalculateSpecialistRating::class);

        Event::listen(AccountDeleted::class, AnonymizeReviewsOnAccountDeleted::class);

        // IP-бакет — грубая защита от флуда: адрес не различает пользователей
        // за одним NAT и мобильным CGNAT. Поэтому кроме IP есть потолок на
        // пользователя и на сам объект жалобы — они и ограничивают спам по
        // существу (проверка IP: tests/Feature/Core/ClientIpResolutionTest.php).
        RateLimiter::for('reports', function (Request $request): array {
            $limits = [
                Limit::perDay(10)->by('ip:'.$request->ip()),
            ];

            $user = $request->user('sanctum');
            if ($user !== null) {
                $limits[] = Limit::perDay(10)->by('user:'.$user->getAuthIdentifier());
            }

            $type = (string) $request->input('reportable_type');
            $id = (string) $request->input('reportable_id');
            if ($type !== '' && $id !== '') {
                $limits[] = Limit::perDay(15)->by('target:'.$type.':'.$id);
            }

            return $limits;
        });

        Route::middleware('api')
            ->prefix('api/v1')
            ->group(__DIR__.'/routes/api.php');
    }
}
