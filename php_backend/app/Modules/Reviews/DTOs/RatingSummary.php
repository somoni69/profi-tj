<?php

declare(strict_types=1);

namespace App\Modules\Reviews\DTOs;

/**
 * Сводка рейтинга мастера: среднее (2 знака) + количество отзывов.
 * Чистая вычислительная логика — покрывается unit-тестами без БД.
 */
final readonly class RatingSummary
{
    public function __construct(
        public string $ratingAvg,
        public int $reviewsCount,
    ) {}

    /**
     * @param  array<int, int|float|string>  $ratings
     */
    public static function fromRatings(array $ratings): self
    {
        $count = count($ratings);

        if ($count === 0) {
            return new self('0.00', 0);
        }

        $avg = round(array_sum(array_map('floatval', $ratings)) / $count, 2);

        return new self(number_format($avg, 2, '.', ''), $count);
    }

    /**
     * Сводка из SQL-агрегата (AVG/COUNT): в PHP не поднимается ни одна строка
     * отзыва (аудит H3 — job тянул все rating в память на каждый отзыв).
     */
    public static function fromAggregate(float|int|string|null $avg, int $count): self
    {
        if ($count <= 0 || $avg === null) {
            return new self('0.00', 0);
        }

        return new self(number_format(round((float) $avg, 2), 2, '.', ''), $count);
    }
}
