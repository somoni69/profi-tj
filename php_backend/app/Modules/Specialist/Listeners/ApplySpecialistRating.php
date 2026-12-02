<?php

declare(strict_types=1);

namespace App\Modules\Specialist\Listeners;

use App\Modules\Reviews\Events\SpecialistRatingUpdated;
use App\Modules\Specialist\Models\SpecialistProfile;
use Illuminate\Support\Facades\DB;

/**
 * Полный пересчёт rating_avg / reviews_count. Анкету создаёт, если её ещё нет.
 */
class ApplySpecialistRating
{
    public function handle(SpecialistRatingUpdated $event): void
    {
        DB::transaction(function () use ($event): void {
            $profile = SpecialistProfile::query()
                ->where('user_id', $event->specialistId)
                ->lockForUpdate()
                ->first();

            if ($profile !== null) {
                $profile->update([
                    'rating_avg' => $event->ratingAvg,
                    'reviews_count' => $event->reviewsCount,
                ]);

                return;
            }

            SpecialistProfile::query()->create([
                'user_id' => $event->specialistId,
                'rating_avg' => $event->ratingAvg,
                'reviews_count' => $event->reviewsCount,
            ]);
        });
    }
}
