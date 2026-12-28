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

        // Цены есть только у конечных (листовых) активных категорий:
        // корневая — группировка без своих цен, деактивированная — выключена
        // админом. В обоих случаях цена отклика/контакта неизвестна → null.
        if ($category === null || ! $category->is_active || $category->parent_id === null) {
            return null;
        }

        return $this->toPricing($category);
    }

    public function pricingForExistingOrder(string $categoryId): ?CategoryPricing
    {
        $category = Category::query()->find($categoryId);

        if ($category === null || $category->parent_id === null) {
            return null;
        }

        return $this->toPricing($category);
    }

    private function toPricing(Category $category): CategoryPricing
    {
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

        // Отключённые админом категории выпадают целиком (аудит M3): иначе
        // мастер оставался в выдаче по деактивированной категории и видел
        // заказы в ней.
        $active = Category::query()
            ->whereIn('id', $ids)
            ->where('is_active', true)
            ->pluck('id')
            ->all();

        if ($active === []) {
            return [];
        }

        $parents = Category::query()
            ->whereIn('id', $active)
            ->where('is_active', true)
            ->pluck('parent_id')
            ->filter()
            ->all();

        $children = Category::query()
            ->whereIn('parent_id', $active)
            ->where('is_active', true)
            ->pluck('id')
            ->all();

        return collect($active)->merge($parents)->merge($children)->unique()->values()->all();
    }
}
