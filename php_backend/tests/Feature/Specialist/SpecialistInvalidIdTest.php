<?php

declare(strict_types=1);

use Illuminate\Support\Facades\DB;
use Tests\Feature\Specialist\Support\CreatesMasters;

/*
| B-M1 (аудит): не-UUID в идентификаторе → 404, а не 500.
| На PostgreSQL сравнение uuid-колонки с невалидной строкой даёт
| SQLSTATE 22P02 (invalid_text_representation) → 500 и шум в логах.
*/

function specialistQueryBindings(): array
{
    return collect(DB::getQueryLog())
        ->flatMap(fn (array $query): array => $query['bindings'] ?? [])
        ->all();
}

it('returns 404 for a non-uuid specialist id without hitting the database', function () {
    DB::flushQueryLog();
    DB::enableQueryLog();

    $this->getJson('/api/v1/specialists/not-a-uuid')->assertNotFound();

    // Запроса с невалидным идентификатором в БД быть не должно.
    expect(specialistQueryBindings())->not->toContain('not-a-uuid');
});

it('returns 404 for a non-uuid service id without hitting the database', function () {
    $profile = CreatesMasters::make();

    DB::flushQueryLog();
    DB::enableQueryLog();

    $this->actingAs($profile->user, 'sanctum')
        ->deleteJson('/api/v1/specialist/services/not-a-uuid')
        ->assertNotFound();

    expect(specialistQueryBindings())->not->toContain('not-a-uuid');
});

it('returns 404 for a non-uuid portfolio id without hitting the database', function () {
    $profile = CreatesMasters::make();

    DB::flushQueryLog();
    DB::enableQueryLog();

    $this->actingAs($profile->user, 'sanctum')
        ->deleteJson('/api/v1/specialist/portfolio/not-a-uuid')
        ->assertNotFound();

    expect(specialistQueryBindings())->not->toContain('not-a-uuid');
});

it('still returns 404 for a well-formed but unknown uuid', function () {
    $this->getJson('/api/v1/specialists/'.str()->uuid7())->assertNotFound();
});
