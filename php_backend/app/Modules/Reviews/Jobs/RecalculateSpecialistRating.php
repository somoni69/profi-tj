<?php

declare(strict_types=1);

namespace App\Modules\Reviews\Jobs;

use App\Modules\Reviews\DTOs\RatingSummary;
use App\Modules\Reviews\Events\ReviewCreated;
use App\Modules\Reviews\Models\Review;
use App\Modules\Specialist\Models\SpecialistProfile;
use Illuminate\Bus\Queueable;
use Illuminate\Contracts\Queue\ShouldQueue;
use Illuminate\Foundation\Bus\Dispatchable;
use Illuminate\Queue\InteractsWithQueue;
use Illuminate\Queue\SerializesModels;
use Illuminate\Support\Facades\DB;

/**
 * Listener-job события ReviewCreated: пересчёт рейтинга мастера.
 *
 * Кросс-модульный эффект (разрешён ТЗ): обновляет ТОЛЬКО поля
 * rating_avg / reviews_count модели SpecialistProfile (модуль Specialist).
 * Пересчёт полный (avg/count всех отзывов), поэтому job идемпотентен.
 */
class RecalculateSpecialistRating implements ShouldQueue
{
    use Dispatchable;
    use InteractsWithQueue;
    use Queueable;
    use SerializesModels;

    public int $tries = 3;

    /** @var array<int, int> */
    public array $backoff = [5, 30];

    public function __construct(
        public ?string $specialistId = null,
    ) {}

    /**
     * Как listener события ReviewCreated (Event::listen) получает $event;
     * как самостоятельно задиспатченный job — работает по $specialistId.
     */
    public function handle(?ReviewCreated $event = null): void
    {
        $this->specialistId = $event?->review->specialist_id ?? $this->specialistId;

        if ($this->specialistId === null) {
            return;
        }

        $this->recalculate();
    }

    public function recalculate(): void
    {
        DB::transaction(function (): void {
            $profile = SpecialistProfile::query()
                ->where('user_id', $this->specialistId)
                ->lockForUpdate()
                ->first();

            $summary = RatingSummary::fromRatings(
                Review::query()
                    ->where('specialist_id', $this->specialistId)
                    ->pluck('rating')
                    ->all(),
            );

            if ($profile !== null) {
                $profile->update([
                    'rating_avg' => $summary->ratingAvg,
                    'reviews_count' => $summary->reviewsCount,
                ]);

                return;
            }

            SpecialistProfile::query()->create([
                'user_id' => $this->specialistId,
                'rating_avg' => $summary->ratingAvg,
                'reviews_count' => $summary->reviewsCount,
            ]);
        });
    }
}
