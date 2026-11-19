<?php

declare(strict_types=1);

use App\Modules\Reviews\DTOs\RatingSummary;

/*
| Wave-2 (агент H): чистая логика пересчёта рейтинга (без БД).
*/

it('returns zero summary for no ratings', function (): void {
    $summary = RatingSummary::fromRatings([]);

    expect($summary->ratingAvg)->toBe('0.00')
        ->and($summary->reviewsCount)->toBe(0);
});

it('computes average rounded to two decimals', function (array $ratings, string $avg, int $count): void {
    $summary = RatingSummary::fromRatings($ratings);

    expect($summary->ratingAvg)->toBe($avg)
        ->and($summary->reviewsCount)->toBe($count);
})->with([
    'single five' => [[5], '5.00', 1],
    'single one' => [[1], '1.00', 1],
    'three reviews 5,4,4' => [[5, 4, 4], '4.33', 3],
    'rounds up 5,5,4' => [[5, 5, 4], '4.67', 3],
    'two reviews 1,2' => [[1, 2], '1.50', 2],
    'all fives' => [[5, 5, 5, 5], '5.00', 4],
    'mixed strings' => [['5', '4', '3'], '4.00', 3],
]);
