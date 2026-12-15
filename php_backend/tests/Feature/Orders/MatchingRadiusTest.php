<?php

declare(strict_types=1);

use App\Modules\Auth\Models\User;
use App\Modules\Catalog\Models\Category;
use App\Modules\Catalog\Models\City;
use App\Modules\Specialist\Contracts\SpecialistDirectory;
use App\Modules\Specialist\Models\SpecialistService;
use Tests\Feature\Specialist\Support\CreatesMasters;

/*
| Подбор мастеров по радиусу: фильтр выполняет СУБД (scopeWithinOwnRadius),
| у каждого мастера свой service_radius_km. Профиль без координат при
| заданных координатах заказа в выборку не попадает.
*/

beforeEach(function () {
    $this->city = City::factory()->create();
    $this->root = Category::factory()->create(['parent_id' => null]);
    $this->leaf = Category::factory()->create(['parent_id' => $this->root->id]);
    $this->client = User::factory()->create();
});

/**
 * Мастера города по категории заказа в радиусе точки Душанбе.
 *
 * @return list<User>
 */
function radiusMasters(City $city, Category $leaf, User $client): array
{
    return app(SpecialistDirectory::class)->mastersToNotify(
        cityId: $city->id,
        exceptUserId: $client->id,
        categoryIds: [$leaf->id],
        latitude: 38.5598,
        longitude: 68.7870,
    )->values()->all();
}

it('includes a master inside the radius', function () {
    $near = CreatesMasters::make(
        ['base_latitude' => 38.5600, 'base_longitude' => 68.7900],
        ['city_id' => $this->city->id],
    );
    SpecialistService::factory()->create([
        'user_id' => $near->user_id,
        'category_id' => $this->leaf->id,
    ]);

    $masters = radiusMasters($this->city, $this->leaf, $this->client);

    expect($masters)->toHaveCount(1)
        ->and($masters[0]->id)->toBe($near->user_id);
});

it('excludes a master outside the radius', function () {
    $far = CreatesMasters::make(
        ['base_latitude' => 40.2826, 'base_longitude' => 69.6222], // Худжанд, ~205 км
        ['city_id' => $this->city->id],
    );
    SpecialistService::factory()->create([
        'user_id' => $far->user_id,
        'category_id' => $this->leaf->id,
    ]);

    expect(radiusMasters($this->city, $this->leaf, $this->client))->toBe([]);
});

it('includes a master without base coordinates (city-level matching)', function () {
    // Расстояние неизвестно — мастер не отсекается по радиусу и участвует
    // в подборе по городу (прежняя семантика PHP-фильтра).
    $noCoords = CreatesMasters::make([], ['city_id' => $this->city->id]);
    SpecialistService::factory()->create([
        'user_id' => $noCoords->user_id,
        'category_id' => $this->leaf->id,
    ]);

    $masters = radiusMasters($this->city, $this->leaf, $this->client);

    expect($masters)->toHaveCount(1)
        ->and($masters[0]->id)->toBe($noCoords->user_id);
});

it('respects the own service radius of the master', function () {
    // ~2.3 км от точки заказа: входит в дефолтные 15 км, но не в 1 км.
    $narrow = CreatesMasters::make(
        ['base_latitude' => 38.5800, 'base_longitude' => 68.7900, 'service_radius_km' => 1],
        ['city_id' => $this->city->id],
    );
    $wide = CreatesMasters::make(
        ['base_latitude' => 38.5800, 'base_longitude' => 68.7900, 'service_radius_km' => 15],
        ['city_id' => $this->city->id],
    );

    SpecialistService::factory()->create([
        'user_id' => $narrow->user_id,
        'category_id' => $this->leaf->id,
    ]);
    SpecialistService::factory()->create([
        'user_id' => $wide->user_id,
        'category_id' => $this->leaf->id,
    ]);

    $masters = radiusMasters($this->city, $this->leaf, $this->client);

    expect($masters)->toHaveCount(1)
        ->and($masters[0]->id)->toBe($wide->user_id);
});

it('keeps every city master when the order has no coordinates', function () {
    $noCoords = CreatesMasters::make([], ['city_id' => $this->city->id]);
    $far = CreatesMasters::make(
        ['base_latitude' => 40.2826, 'base_longitude' => 69.6222],
        ['city_id' => $this->city->id],
    );

    SpecialistService::factory()->create([
        'user_id' => $noCoords->user_id,
        'category_id' => $this->leaf->id,
    ]);
    SpecialistService::factory()->create([
        'user_id' => $far->user_id,
        'category_id' => $this->leaf->id,
    ]);

    $masters = app(SpecialistDirectory::class)->mastersToNotify(
        cityId: $this->city->id,
        exceptUserId: $this->client->id,
        categoryIds: [$this->leaf->id],
        latitude: null,
        longitude: null,
    )->values()->all();

    expect($masters)->toHaveCount(2);
});
