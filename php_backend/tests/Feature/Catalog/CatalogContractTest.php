<?php

declare(strict_types=1);

use Database\Seeders\TajikistanCatalogSeeder;
use Illuminate\Support\Facades\Artisan;

/*
| Контракт каталога (аудит C3): сидер бэкенда — источник правды.
| Fixture web_landing/src/lib/__tests__/fixtures/backend-catalog.json
| генерируется `php artisan catalog:export`; этот тест ловит дрейф сидера,
| витetest catalog.contract.test.ts ловит дрейф веб-каталога.
*/

it('backend catalog matches the committed web fixture', function (): void {
    $this->seed(TajikistanCatalogSeeder::class);

    Artisan::call('catalog:export');
    $exported = json_decode(Artisan::output(), true, 512, JSON_THROW_ON_ERROR);

    $fixturePath = base_path('../web_landing/src/lib/__tests__/fixtures/backend-catalog.json');
    $fixture = json_decode(file_get_contents($fixturePath), true, 512, JSON_THROW_ON_ERROR);

    expect($exported)->toEqual($fixture);
});
