<?php

declare(strict_types=1);

use App\Modules\Catalog\Contracts\CatalogReader;
use App\Modules\Catalog\Models\Category;

/*
| Цены категории: pricing() отдаёт цену только для активной ЛИСТОВОЙ
| категории. У корневой (группирующей) категории своих цен нет, а
| деактивированная админом цена не продаётся — в обоих случаях null.
*/

it('returns the name and parent of an active leaf category', function () {
    $root = Category::factory()->create(['parent_id' => null]);
    $leaf = Category::factory()->create([
        'parent_id' => $root->id,
    ]);

    $info = app(CatalogReader::class)->info($leaf->id);

    expect($info)->not->toBeNull()
        ->and($info->id)->toBe($leaf->id)
        ->and($info->parentId)->toBe($root->id);
});

it('returns null for a root category', function () {
    $root = Category::factory()->create(['parent_id' => null]);

    expect(app(CatalogReader::class)->info($root->id))->toBeNull();
});

it('returns null for a deactivated leaf category', function () {
    $leaf = Category::factory()->create(['is_active' => false]);

    expect(app(CatalogReader::class)->info($leaf->id))->toBeNull();
});

it('returns null for a deactivated root category', function () {
    $root = Category::factory()->create(['parent_id' => null, 'is_active' => false]);

    expect(app(CatalogReader::class)->info($root->id))->toBeNull();
});

it('does not accept orders in a deactivated leaf', function () {
    $leaf = Category::factory()->create(['is_active' => false]);

    expect(app(CatalogReader::class)->acceptsOrders($leaf->id))->toBeFalse();
});

it('returns null for an unknown category', function () {
    expect(app(CatalogReader::class)->info('01999999-9999-7999-8999-999999999999'))->toBeNull();
});
