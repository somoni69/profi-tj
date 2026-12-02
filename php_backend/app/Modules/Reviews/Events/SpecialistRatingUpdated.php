<?php

declare(strict_types=1);

namespace App\Modules\Reviews\Events;

use Illuminate\Foundation\Events\Dispatchable;
use Illuminate\Queue\SerializesModels;

/**
 * Пересчёт рейтинга завершён. Пишет анкету слушатель модуля Specialist.
 */
class SpecialistRatingUpdated
{
    use Dispatchable;
    use SerializesModels;
    public function __construct(
        public string $specialistId,
        public string $ratingAvg,
        public int $reviewsCount,
    ) {}
}
