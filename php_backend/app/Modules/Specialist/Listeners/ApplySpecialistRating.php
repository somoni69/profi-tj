<?php

declare(strict_types=1);

namespace App\Modules\Specialist\Listeners;

use App\Modules\Reviews\Contracts\RatingAggregator;
use App\Modules\Reviews\Events\SpecialistRatingUpdated;
use App\Modules\Specialist\Models\SpecialistProfile;
use Illuminate\Support\Facades\DB;

/**
 * Полный пересчёт rating_avg / reviews_count. Анкету создаёт, если её ещё нет.
 *
 * Агрегат считается ВНУТРИ транзакции под блокировкой строки анкеты (аудит H3):
 * два отзыва подряд дают два job'а, и раньше последним мог выполниться тот,
 * что прочитал N-1 отзывов — рейтинг оставался устаревшим навсегда.
 */
class ApplySpecialistRating
{
    public function __construct(
        private readonly RatingAggregator $ratings,
    ) {}

    public function handle(SpecialistRatingUpdated $event): void
    {
        DB::transaction(function () use ($event): void {
            $profile = SpecialistProfile::query()
                ->where('user_id', $event->specialistId)
                ->lockForUpdate()
                ->first();

            // Читаем отзывы ПОСЛЕ получения блокировки: параллельный job уже
            // закоммитил свою строку, поэтому видим актуальный набор.
            $summary = $this->ratings->summarize($event->specialistId);

            if ($profile !== null) {
                $profile->update([
                    'rating_avg' => $summary->ratingAvg,
                    'reviews_count' => $summary->reviewsCount,
                ]);

                return;
            }

            SpecialistProfile::query()->create([
                'user_id' => $event->specialistId,
                'rating_avg' => $summary->ratingAvg,
                'reviews_count' => $summary->reviewsCount,
            ]);
        });
    }
}
