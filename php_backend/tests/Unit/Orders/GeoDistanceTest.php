<?php

declare(strict_types=1);

use App\Modules\Specialist\Services\GeoMatching;

/*
| Unit: Haversine (чистая математика, без БД) — fallback гео-матчинга.
*/

it('computes zero distance for identical points', function () {
    expect(GeoMatching::distanceKm(38.5598, 68.7870, 38.5598, 68.7870))->toBe(0.0);
});

it('computes Dushanbe-Khujand distance (~205 km)', function () {
    $distance = GeoMatching::distanceKm(38.5598, 68.7870, 40.2826, 69.6222);

    expect($distance)->toBeGreaterThan(190.0)->toBeLessThan(220.0);
});

it('is symmetric', function () {
    $a = GeoMatching::distanceKm(38.5598, 68.7870, 38.75, 69.05);
    $b = GeoMatching::distanceKm(38.75, 69.05, 38.5598, 68.7870);

    expect(abs($a - $b))->toBeLessThan(0.000001);
});

it('computes short city distances accurately', function () {
    // ~0.3 км внутри Душанбе.
    $distance = GeoMatching::distanceKm(38.5598, 68.7870, 38.5600, 68.7900);

    expect($distance)->toBeGreaterThan(0.1)->toBeLessThan(0.5);
});

it('treats masters without base point as within radius (city-level match)', function () {
    expect(GeoMatching::isWithinRadius(null, null, 38.5598, 68.7870, 15.0))->toBeTrue();
});

it('checks radius boundary correctly', function () {
    // Точка в ~31 км от Душанбе.
    expect(GeoMatching::isWithinRadius(38.75, 69.05, 38.5598, 68.7870, 15.0))->toBeFalse()
        ->and(GeoMatching::isWithinRadius(38.75, 69.05, 38.5598, 68.7870, 50.0))->toBeTrue();
});
