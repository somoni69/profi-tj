<?php

declare(strict_types=1);

use App\Modules\Billing\Support\Money;

it('converts money strings to integer cents', function (string $value, int $cents) {
    expect(Money::toCents($value))->toBe($cents);
})->with([
    ['5.00', 500],
    ['0.00', 0],
    ['100.00', 10000],
    ['0.01', 1],
    ['9.99', 999],
    ['-3.00', -300],
    ['-0.05', -5],
    ['12345678.90', 1234567890],
]);

it('rounds the third decimal half-up consistently (L2)', function (string $value, int $cents) {
    expect(Money::toCents($value))->toBe($cents);
})->with([
    ['1.005', 101],
    ['1.015', 102],
    ['1.004', 100],
    ['-1.005', -101],
    ['0.1', 10],
    ['7', 700],
]);

it('accepts numeric input without float drift', function () {
    expect(Money::toCents(5))->toBe(500)
        ->and(Money::toCents(0.1 + 0.2))->toBe(30)
        ->and(Money::toCents('0.29'))->toBe(29);
});

it('formats cents back to decimal strings', function (int $cents, string $expected) {
    expect(Money::format($cents))->toBe($expected);
})->with([
    [500, '5.00'],
    [0, '0.00'],
    [5, '0.05'],
    [10000, '100.00'],
    [-300, '-3.00'],
    [-5, '-0.05'],
]);

it('compares amounts with cent precision', function () {
    expect(Money::equals('50.00', '50'))->toBeTrue()
        ->and(Money::equals('50.00', '50.01'))->toBeFalse()
        ->and(Money::equals('0.10', 0.1))->toBeTrue();
});
