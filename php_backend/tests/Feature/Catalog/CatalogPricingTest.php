<?php

declare(strict_types=1);

use App\Modules\Catalog\Contracts\CatalogReader;
use App\Modules\Catalog\Models\Category;

/*
| Цены категории: pricing() отдаёт цену только для активной ЛИСТОВОЙ
| категории. У корневой (группирующей) категории своих цен нет, а
| деактивированная админом цена не продаётся — в обоих случаях null.
*/

it('returns the pricing of an active leaf category', function () {
    $root = Category::factory()->create(['parent_id' => null]);
    $leaf = Category::factory()->create([
        'parent_id' => $root->id,
        'lead_price_tjs' => '5.00',
        'contact_open_price_tjs' => '12.00',
    ]);

    $pricing = app(CatalogReader::class)->pricing($leaf->id);

    expect($pricing)->not->toBeNull()
        ->and($pricing->id)->toBe($leaf->id)
        ->and($pricing->parentId)->toBe($root->id)
        ->and($pricing->leadPriceTjs)->toBe('5.00')
        ->and($pricing->contactOpenPriceTjs)->toBe('12.00');
});

it('returns null for a root category', function () {
    $root = Category::factory()->create(['parent_id' => null]);

    expect(app(CatalogReader::class)->pricing($root->id))->toBeNull();
});

it('returns null for a deactivated leaf category', function () {
    $leaf = Category::factory()->create(['is_active' => false]);

    expect(app(CatalogReader::class)->pricing($leaf->id))->toBeNull();
});

it('returns null for a deactivated root category', function () {
    $root = Category::factory()->create(['parent_id' => null, 'is_active' => false]);

    expect(app(CatalogReader::class)->pricing($root->id))->toBeNull();
});

it('keeps the pricing of a deactivated leaf for existing orders only', function () {
    $leaf = Category::factory()->create([
        'contact_open_price_tjs' => '12.00',
        'is_active' => false,
    ]);
    $catalog = app(CatalogReader::class);

    expect($catalog->pricing($leaf->id))->toBeNull()
        ->and($catalog->pricingForExistingOrder($leaf->id)?->contactOpenPriceTjs)->toBe('12.00')
        // У корневой категории цены нет и для живых заказов.
        ->and($catalog->pricingForExistingOrder($leaf->parent_id))->toBeNull();
});

it('returns null for an unknown category', function () {
    expect(app(CatalogReader::class)->pricing('01999999-9999-7999-8999-999999999999'))->toBeNull();
});
