<?php

declare(strict_types=1);

use App\Modules\Catalog\Http\Controllers\CatalogController;
use App\Modules\Catalog\Models\Category;
use App\Modules\Catalog\Models\City;
use App\Modules\Catalog\Models\District;
use Illuminate\Support\Facades\Cache;

/*
| Catalog (public, Guest Mode): дерево активных категорий, города с районами,
| кэш 5 минут.
*/

it('returns the active category tree with nested children', function () {
    $root = Category::factory()->create(['sort_order' => 1, 'name_ru' => 'Сантехника', 'name_tg' => 'Сантехника ТГ']);
    $child = Category::factory()->create(['parent_id' => $root->id, 'sort_order' => 1, 'lead_price_tjs' => '5.00']);
    Category::factory()->create(['parent_id' => $root->id, 'is_active' => false]); // неактивный ребёнок
    Category::factory()->create(['is_active' => false]); // неактивный корень

    $response = $this->getJson('/api/v1/catalog/categories');

    $response->assertOk()
        ->assertJsonCount(1, 'data')
        ->assertJsonPath('data.0.id', $root->id)
        ->assertJsonPath('data.0.slug', $root->slug)
        ->assertJsonPath('data.0.name_ru', 'Сантехника')
        ->assertJsonPath('data.0.name_tg', 'Сантехника ТГ')
        ->assertJsonCount(1, 'data.0.children')
        ->assertJsonPath('data.0.children.0.id', $child->id)
        ->assertJsonPath('data.0.children.0.parent_id', $root->id)
        ->assertJsonPath('data.0.children.0.lead_price_tjs', '5.00')
        ->assertJsonPath('data.0.children.0.contact_open_price_tjs', '10.00')
        ->assertJsonPath('data.0.children.0.children', []);

    expect($response->json('data.0'))->toHaveKeys([
        'id', 'parent_id', 'slug', 'name_ru', 'name_tg', 'icon_svg',
        'lead_price_tjs', 'contact_open_price_tjs', 'sort_order', 'children',
    ]);
});

it('sorts categories by sort_order', function () {
    $second = Category::factory()->create(['sort_order' => 2]);
    $first = Category::factory()->create(['sort_order' => 1]);

    $this->getJson('/api/v1/catalog/categories')
        ->assertOk()
        ->assertJsonPath('data.0.id', $first->id)
        ->assertJsonPath('data.1.id', $second->id);
});

it('caches the category tree for 5 minutes', function () {
    $root = Category::factory()->create();

    $this->getJson('/api/v1/catalog/categories')->assertOk()->assertJsonCount(1, 'data');

    expect(Cache::has(CatalogController::CATEGORIES_CACHE_KEY))->toBeTrue();

    // Новая категория не видна, пока жив кэш.
    Category::factory()->create(['name_ru' => 'Новая категория']);
    $this->getJson('/api/v1/catalog/categories')->assertOk()->assertJsonCount(1, 'data');

    Cache::forget(CatalogController::CATEGORIES_CACHE_KEY);
    $this->getJson('/api/v1/catalog/categories')->assertOk()->assertJsonCount(2, 'data');
});

it('returns active cities with districts', function () {
    $city = City::factory()->create(['slug' => 'dushanbe', 'name_ru' => 'Душанбе', 'name_tg' => 'Душанбе ТГ']);
    $district = District::factory()->create(['city_id' => $city->id, 'name_ru' => 'Сино']);
    City::factory()->create(['is_active' => false]);

    $response = $this->getJson('/api/v1/catalog/cities');

    $response->assertOk()
        ->assertJsonCount(1, 'data')
        ->assertJsonPath('data.0.id', $city->id)
        ->assertJsonPath('data.0.slug', 'dushanbe')
        ->assertJsonPath('data.0.name_ru', 'Душанбе')
        ->assertJsonPath('data.0.districts.0.id', $district->id)
        ->assertJsonPath('data.0.districts.0.name_ru', 'Сино');

    expect($response->json('data.0'))->toHaveKeys(['id', 'slug', 'name_ru', 'name_tg', 'center_lat', 'center_lng', 'districts']);
});

it('caches cities', function () {
    City::factory()->create();

    $this->getJson('/api/v1/catalog/cities')->assertOk()->assertJsonCount(1, 'data');

    City::factory()->create();
    $this->getJson('/api/v1/catalog/cities')->assertOk()->assertJsonCount(1, 'data');

    Cache::forget(CatalogController::CITIES_CACHE_KEY);
    $this->getJson('/api/v1/catalog/cities')->assertOk()->assertJsonCount(2, 'data');
});

it('serves catalog to guests without auth', function () {
    $this->getJson('/api/v1/catalog/categories')->assertOk();
    $this->getJson('/api/v1/catalog/cities')->assertOk();
});