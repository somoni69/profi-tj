<?php

declare(strict_types=1);

use App\Modules\Catalog\Models\Category;
use App\Modules\Catalog\Models\City;
use App\Modules\Specialist\Models\SpecialistService;
use Tests\Feature\Specialist\Support\CreatesMasters;

/*
| Публичный список мастеров: фильтры, сортировка, пагинация,
| гео-фильтр (Haversine fallback на SQLite).
*/

it('lists specialists publicly with card fields', function () {
    $city = City::factory()->create(['name_ru' => 'Душанбе']);
    $profile = CreatesMasters::make(
        ['bio' => 'Сантехник с 10-летним опытом', 'experience_years' => 10, 'rating_avg' => '4.80', 'reviews_count' => 12],
        ['city_id' => $city->id, 'name' => 'Усто Рахим'],
    );
    $category = Category::factory()->create();
    SpecialistService::factory()->create([
        'user_id' => $profile->user_id,
        'category_id' => $category->id,
        'price_from_tjs' => '50.00',
        'price_unit' => 'project',
    ]);

    $response = $this->getJson('/api/v1/specialists');

    $response->assertOk()
        ->assertJsonCount(1, 'data')
        ->assertJsonPath('data.0.id', $profile->user_id)
        ->assertJsonPath('data.0.name', 'Усто Рахим')
        ->assertJsonPath('data.0.bio', 'Сантехник с 10-летним опытом')
        ->assertJsonPath('data.0.experience_years', 10)
        ->assertJsonPath('data.0.rating_avg', '4.80')
        ->assertJsonPath('data.0.reviews_count', 12)
        ->assertJsonPath('data.0.is_verified_passport', false)
        ->assertJsonPath('data.0.is_available', true)
        ->assertJsonPath('data.0.city.id', $city->id)
        ->assertJsonPath('data.0.city.name_ru', 'Душанбе')
        ->assertJsonPath('data.0.services.0.category_id', $category->id)
        ->assertJsonPath('data.0.services.0.price_from_tjs', '50.00')
        ->assertJsonPath('data.0.services.0.price_unit', 'project')
        ->assertJsonPath('meta.per_page', 20);

    expect($response->json('data.0'))->not->toHaveKey('distance_km');
});

it('excludes non-activated and blocked masters', function () {
    CreatesMasters::make(); // активный
    CreatesMasters::make([], ['is_specialist_activated' => false]);
    CreatesMasters::make([], ['status' => 'blocked']);

    $this->getJson('/api/v1/specialists')->assertOk()->assertJsonCount(1, 'data');
});

it('filters by category including subcategories', function () {
    $root = Category::factory()->create();
    $leaf = Category::factory()->create(['parent_id' => $root->id]);
    $other = Category::factory()->create();

    $masterLeaf = CreatesMasters::make();
    SpecialistService::factory()->create(['user_id' => $masterLeaf->user_id, 'category_id' => $leaf->id]);

    $masterOther = CreatesMasters::make();
    SpecialistService::factory()->create(['user_id' => $masterOther->user_id, 'category_id' => $other->id]);

    // Фильтр по корню показывает мастеров подкатегорий.
    $this->getJson('/api/v1/specialists?category_id='.$root->id)
        ->assertOk()
        ->assertJsonCount(1, 'data')
        ->assertJsonPath('data.0.id', $masterLeaf->user_id);

    $this->getJson('/api/v1/specialists?category_id='.$leaf->id)
        ->assertOk()
        ->assertJsonCount(1, 'data');
});

it('filters by city and search query', function () {
    $dushanbe = City::factory()->create();
    $khujand = City::factory()->create();

    $rahim = CreatesMasters::make([], ['city_id' => $dushanbe->id, 'name' => 'Рахим Сантехник']);
    CreatesMasters::make([], ['city_id' => $khujand->id, 'name' => 'Али Электрик']);

    $this->getJson('/api/v1/specialists?city_id='.$dushanbe->id)
        ->assertOk()
        ->assertJsonCount(1, 'data')
        ->assertJsonPath('data.0.id', $rahim->user_id);

    $this->getJson('/api/v1/specialists?q='.urlencode('Электрик'))
        ->assertOk()
        ->assertJsonCount(1, 'data');

    $this->getJson('/api/v1/specialists?q='.urlencode('Сантехник'))
        ->assertOk()
        ->assertJsonCount(1, 'data')
        ->assertJsonPath('data.0.id', $rahim->user_id);
});

it('searches the specialist list regardless of letter case', function () {
    CreatesMasters::make([], ['name' => 'John Smith']);

    // Регистр не должен влиять на выдачу: обычный LIKE на PostgreSQL
    // регистр учитывает, поэтому поиск шёл через
    // whereLike(caseSensitive: false) — ILIKE на PG, LIKE на SQLite.
    $this->getJson('/api/v1/specialists?q='.urlencode('john'))
        ->assertOk()
        ->assertJsonCount(1, 'data');
});

it('sorts by rating and experience', function () {
    $topRated = CreatesMasters::make(['rating_avg' => '4.90', 'experience_years' => 2]);
    $experienced = CreatesMasters::make(['rating_avg' => '4.10', 'experience_years' => 20]);

    $this->getJson('/api/v1/specialists?sort=rating')
        ->assertOk()
        ->assertJsonPath('data.0.id', $topRated->user_id);

    $this->getJson('/api/v1/specialists?sort=experience')
        ->assertOk()
        ->assertJsonPath('data.0.id', $experienced->user_id);
});

it('paginates with per_page 20', function () {
    CreatesMasters::make();
    for ($i = 0; $i < 24; $i++) {
        CreatesMasters::make();
    }

    $response = $this->getJson('/api/v1/specialists');

    $response->assertOk()
        ->assertJsonCount(20, 'data')
        ->assertJsonPath('meta.total', 25)
        ->assertJsonPath('meta.per_page', 20)
        ->assertJsonPath('meta.last_page', 2);

    $this->getJson('/api/v1/specialists?page=2')->assertOk()->assertJsonCount(5, 'data');
});

it('filters by geo radius using haversine fallback and returns distance_km', function () {
    // Душанбе: 38.5598, 68.7870. Мастер рядом (~0.3 км) и мастер в ~31 км.
    $near = CreatesMasters::make(['base_latitude' => 38.5600, 'base_longitude' => 68.7900]);
    $far = CreatesMasters::make(['base_latitude' => 38.7500, 'base_longitude' => 69.0500]);
    CreatesMasters::make(); // без координат — не попадает в гео-выдачу

    $response = $this->getJson('/api/v1/specialists?lat=38.5598&lng=68.7870&radius_km=15');

    $response->assertOk()
        ->assertJsonCount(1, 'data')
        ->assertJsonPath('data.0.id', $near->user_id);

    $distance = $response->json('data.0.distance_km');
    expect($distance)->toBeNumeric()->toBeLessThan(1);

    // Радиус по умолчанию (15 км из config/profi.php) — тот же результат.
    $this->getJson('/api/v1/specialists?lat=38.5598&lng=68.7870')
        ->assertOk()
        ->assertJsonCount(1, 'data')
        ->assertJsonPath('data.0.id', $near->user_id);

    // Большой радиус захватывает обоих мастеров с координатами.
    $this->getJson('/api/v1/specialists?lat=38.5598&lng=68.7870&radius_km=50')
        ->assertOk()
        ->assertJsonCount(2, 'data');
});

it('requires lat and lng together', function () {
    $this->getJson('/api/v1/specialists?lat=38.55')->assertStatus(422);
    $this->getJson('/api/v1/specialists?lng=68.78')->assertStatus(422);
});
