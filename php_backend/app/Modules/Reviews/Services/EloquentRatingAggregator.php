<?php

declare(strict_types=1);

namespace App\Modules\Reviews\Services;

use App\Modules\Reviews\Contracts\RatingAggregator;
use App\Modules\Reviews\DTOs\RatingSummary;
use App\Modules\Reviews\Models\Review;

/**
 * Рейтинг мастера одним SQL-агрегатом (AVG + COUNT) — без загрузки строк в PHP.
 */
class EloquentRatingAggregator implements RatingAggregator
{
    public function summarize(string $specialistId): RatingSummary
    {
        $row = Review::query()
            ->where('specialist_id', $specialistId)
            ->whereNull('hidden_at')
            ->selectRaw('COUNT(*) AS reviews_count, AVG(rating) AS rating_avg')
            ->first();

        return RatingSummary::fromAggregate(
            $row?->rating_avg,
            (int) ($row?->reviews_count ?? 0),
        );
    }
}
