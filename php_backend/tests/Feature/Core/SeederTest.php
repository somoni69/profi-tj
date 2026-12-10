<?php

declare(strict_types=1);

use App\Modules\Catalog\Models\Category;
use App\Modules\Catalog\Models\City;
use App\Modules\Catalog\Models\District;
use Database\Seeders\TajikistanCatalogSeeder;

/*
| Wave-1: каталог Таджикистана — города, районы Душанбе,
| категории ru/tg с ценами отклика 3–10 TJS, идемпотентность.
*/

beforeEach(function () {
    $this->seed(TajikistanCatalogSeeder::class);
});

it('seeds 6 tajikistan cities with coordinates and tg names', function () {
    expect(City::count())->toBe(6);

    $dushanbe = City::where('slug', 'dushanbe')->first();
    expect($dushanbe)->not->toBeNull()
        ->and($dushanbe->name_ru)->toBe('Душанбе')
        ->and($dushanbe->name_tg)->toBe('Душанбе')
        ->and($dushanbe->center_lat)->toBe('38.5598000')
        ->and($dushanbe->center_lng)->toBe('68.7870000');

    $khujand = City::where('slug', 'khujand')->first();
    expect($khujand->name_tg)->toBe('Хуҷанд');

    foreach (['bokhtar', 'kulob', 'kanibadam', 'istaravshan'] as $slug) {
        expect(City::where('slug', $slug)->exists())->toBeTrue();
    }

    expect(City::whereNull('name_tg')->orWhere('name_tg', '')->count())->toBe(0);
});

it('seeds dushanbe districts including the four required ones', function () {
    $dushanbe = City::where('slug', 'dushanbe')->first();
    $districts = District::where('city_id', $dushanbe->id)->pluck('name_ru');

    expect($districts->count())->toBeGreaterThanOrEqual(4);

    foreach (['И. Сомони', 'Сино', 'Фирдавси', 'Шохмансур'] as $name) {
        expect($districts)->toContain($name);
    }

    $somoni = District::where('city_id', $dushanbe->id)->where('name_ru', 'И. Сомони')->first();
    expect($somoni->name_tg)->toBe('И. Сомонӣ');
});

it('seeds 5 root categories and 25-30 subcategories', function () {
    $roots = Category::whereNull('parent_id')->get();
    $children = Category::whereNotNull('parent_id')->get();

    expect($roots)->toHaveCount(5)
        ->and($children->count())->toBeGreaterThanOrEqual(25)
        ->and($children->count())->toBeLessThanOrEqual(30);

    foreach ($roots as $root) {
        expect($root->children)->not->toBeEmpty();
    }
});

it('prices leaf leads between 3 and 10 TJS with contact open price', function () {
    $leaves = Category::whereNotNull('parent_id')->get();

    foreach ($leaves as $leaf) {
        $lead = (float) $leaf->lead_price_tjs;
        expect($lead)->toBeGreaterThanOrEqual(3.0)
            ->and($lead)->toBeLessThanOrEqual(10.0)
            ->and((float) $leaf->contact_open_price_tjs)->toBeGreaterThan(0);
    }
});

it('fills non-empty name_ru and name_tg for every category', function () {
    foreach (Category::all() as $category) {
        expect(trim((string) $category->name_ru))->not->toBeEmpty()
            ->and(trim((string) $category->name_tg))->not->toBeEmpty();
    }
});

it('is idempotent on repeated seeding', function () {
    $citiesBefore = City::count();
    $districtsBefore = District::count();
    $categoriesBefore = Category::count();

    $this->seed(TajikistanCatalogSeeder::class);
    $this->seed(TajikistanCatalogSeeder::class);

    expect(City::count())->toBe($citiesBefore)
        ->and(District::count())->toBe($districtsBefore)
        ->and(Category::count())->toBe($categoriesBefore);
});
