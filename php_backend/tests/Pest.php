<?php

declare(strict_types=1);

use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Str;
use Tests\TestCase;

/*
|--------------------------------------------------------------------------
| Test Case
|--------------------------------------------------------------------------
| Pest harness ядра (wave-1, агент A). Feature-тесты всех модулей получают
| RefreshDatabase (SQLite :memory: из phpunit.xml). Unit — без БД.
*/

pest()->extend(TestCase::class)
    ->use(RefreshDatabase::class)
    ->in('Feature');

pest()->extend(TestCase::class)->in('Unit');

/*
|--------------------------------------------------------------------------
| Expectations
|--------------------------------------------------------------------------
*/

expect()->extend('toBeUuidV7', function () {
    expect($this->value)->toBeString()
        ->and(Str::isUuid($this->value))->toBeTrue('Value is not a valid UUID')
        ->and(substr($this->value, 14, 1))->toBe('7', 'UUID version nibble must be 7');

    return $this;
});

/*
|--------------------------------------------------------------------------
| Functions
|--------------------------------------------------------------------------
*/

// Общие хелперы тестов добавляются сюда по мере необходимости.
