<?php

declare(strict_types=1);

namespace App\Modules\Reviews\Events;

use Illuminate\Foundation\Events\Dispatchable;
use Illuminate\Queue\SerializesModels;

/**
 * Сигнал «рейтинг мастера надо пересчитать». Пишет анкету слушатель модуля
 * Specialist.
 *
 * Снимок рейтинга в событии НЕ передаётся (аудит H3): job читал отзывы вне
 * транзакции, и при двух отзывах подряд последним мог выполниться job,
 * прочитавший N-1 строк — рейтинг оставался навсегда устаревшим.
 * Агрегат считает слушатель ПОД блокировкой строки анкеты.
 */
class SpecialistRatingUpdated
{
    use Dispatchable;
    use SerializesModels;

    public function __construct(
        public string $specialistId,
    ) {}
}
