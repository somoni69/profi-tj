<?php

declare(strict_types=1);

namespace App\Modules\Catalog\Services;

use App\Modules\Catalog\Contracts\CatalogReader;
use App\Modules\Catalog\DTOs\CategoryInfo;
use App\Modules\Catalog\Models\Category;

class EloquentCatalogReader implements CatalogReader
{
    public function acceptsOrders(string $categoryId): bool
    {
        return $this->info($categoryId) !== null;
    }

    public function info(string $categoryId): ?CategoryInfo
    {
        $category = Category::query()->find($categoryId);

        // Корневая категория — только группировка, отключённую выключил админ.
        if ($category === null || ! $category->is_active || $category->parent_id === null) {
            return null;
        }

        return new CategoryInfo(
            id: $category->id,
            parentId: $category->parent_id,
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
