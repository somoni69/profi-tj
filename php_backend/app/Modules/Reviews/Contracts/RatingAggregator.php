<?php

declare(strict_types=1);

namespace App\Modules\Reviews\Contracts;

use App\Modules\Reviews\DTOs\RatingSummary;

/**
 * Агрегат рейтинга мастера по его отзывам.
 *
 * Нужен модулю Specialist, чтобы пересчитывать рейтинг ПОД блокировкой строки
 * анкеты (аудит H3): снимок, посчитанный job'ом до транзакции, мог устареть.
 */
interface RatingAggregator
{
    public function summarize(string $specialistId): RatingSummary;
}
