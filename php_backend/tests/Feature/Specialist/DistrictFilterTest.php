<?php

declare(strict_types=1);

use App\Modules\Catalog\Models\City;
use Tests\Feature\Specialist\Support\CreatesMasters;

/*
| district_id в GET /specialists: у мастера в схеме нет района (только город
| и гео-точка), поэтому фильтр нечем наполнить. Раньше параметр принимался и
| молча игнорировался — клиент получал неотфильтрованный список. Теперь 422.
*/

it('rejects district_id in the specialists list instead of silently ignoring it', function () {
    $city = City::factory()->create(['name_ru' => 'Душанбе']);
    CreatesMasters::make([], ['city_id' => $city->id, 'name' => 'Усто Рахим']);

    $this->getJson('/api/v1/specialists?district_id=018f5a10-7c2a-7a11-8b01-0000000000d1')
        ->assertStatus(422)
        ->assertJsonValidationErrors(['district_id']);
});

it('still lists specialists without district_id', function () {
    $city = City::factory()->create(['name_ru' => 'Душанбе']);
    $profile = CreatesMasters::make([], ['city_id' => $city->id, 'name' => 'Усто Рахим']);

    $this->getJson('/api/v1/specialists')
        ->assertOk()
        ->assertJsonCount(1, 'data')
        ->assertJsonPath('data.0.id', $profile->user_id);
});

it('rejects an empty district_id only when it is actually sent', function () {
    $city = City::factory()->create(['name_ru' => 'Душанбе']);
    CreatesMasters::make([], ['city_id' => $city->id, 'name' => 'Усто Рахим']);

    // Пустое значение фильтра не считается переданным — список отдаётся.
    $this->getJson('/api/v1/specialists?district_id=')
        ->assertOk();
});
