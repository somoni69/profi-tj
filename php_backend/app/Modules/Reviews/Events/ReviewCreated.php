<?php

declare(strict_types=1);

namespace App\Modules\Reviews\Events;

use App\Modules\Reviews\Models\Review;
use Illuminate\Contracts\Events\ShouldDispatchAfterCommit;
use Illuminate\Foundation\Events\Dispatchable;
use Illuminate\Queue\SerializesModels;

/**
 * Отзыв создан → пересчёт rating_avg/reviews_count мастера
 * (listener-job RecalculateSpecialistRating).
 */
class ReviewCreated implements ShouldDispatchAfterCommit
{
    use Dispatchable;
    use SerializesModels;

    public function __construct(
        public Review $review,
    ) {}
}
