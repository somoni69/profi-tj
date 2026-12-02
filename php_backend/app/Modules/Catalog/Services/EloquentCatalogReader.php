<?php

declare(strict_types=1);

namespace App\Modules\Catalog\Services;

use App\Modules\Catalog\Contracts\CatalogReader;
use App\Modules\Catalog\DTOs\CategoryPricing;
use App\Modules\Catalog\Models\Category;

class EloquentCatalogReader implements CatalogReader
{
    public function pricing(string $categoryId): ?CategoryPricing
    {
        $category = Category::query()->find($categoryId);

        if ($category === null) {
            return null;
        }

        return new CategoryPricing(
            id: $category->id,
            parentId: $category->parent_id,
            leadPriceTjs: number_format((float) $category->lead_price_tjs, 2, '.', ''),
            contactOpenPriceTjs: number_format((float) $category->contact_open_price_tjs, 2, '.', ''),
            nameRu: (string) $category->name_ru,
            nameTg: (string) $category->name_tg,
        );
    }

    public function withRelatives(array $categoryIds): array
    {
        $ids = array_values(array_filter($categoryIds, fn ($id): bool => is_string($id) && $id !== ''));

        if ($ids === []) {
            return [];
        }

        $parents = Category::query()
            ->whereIn('id', $ids)
            ->pluck('parent_id')
            ->filter()
            ->all();

        $children = Category::query()
            ->whereIn('parent_id', $ids)
            ->pluck('id')
            ->all();

        return collect($ids)->merge($parents)->merge($children)->unique()->values()->all();
    }
}
