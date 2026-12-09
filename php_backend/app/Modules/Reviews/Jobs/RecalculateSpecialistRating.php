<?php

declare(strict_types=1);

namespace App\Modules\Reviews\Jobs;

use App\Modules\Reviews\Events\ReviewCreated;
use App\Modules\Reviews\Events\SpecialistRatingUpdated;
use Illuminate\Bus\Queueable;
use Illuminate\Contracts\Queue\ShouldQueue;
use Illuminate\Foundation\Bus\Dispatchable;
use Illuminate\Queue\InteractsWithQueue;
use Illuminate\Queue\SerializesModels;

/**
 * Listener-job события ReviewCreated: полный пересчёт рейтинга.
 * Запись в анкету делает слушатель Specialist по событию SpecialistRatingUpdated.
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
        // Агрегат НЕ считаем здесь (аудит H3): снимок вне транзакции устаревает.
        // Слушатель Specialist считает его под блокировкой строки анкеты.
        SpecialistRatingUpdated::dispatch($this->specialistId);
    }
}
