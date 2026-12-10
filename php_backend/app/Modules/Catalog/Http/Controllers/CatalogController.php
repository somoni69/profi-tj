<?php

declare(strict_types=1);

namespace App\Modules\Catalog\Http\Controllers;

use App\Modules\Catalog\Http\Resources\CategoryResource;
use App\Modules\Catalog\Http\Resources\CityResource;
use App\Modules\Catalog\Models\Category;
use App\Modules\Catalog\Models\City;
use Illuminate\Http\JsonResponse;
use Illuminate\Support\Facades\Cache;

/**
 * Публичный каталог (Guest Mode): дерево категорий и города с районами.
 * Кэш 5 минут (Cache::remember; array-драйвер в тестах, Redis в проде).
 */
class CatalogController
{
    private const CACHE_TTL_SECONDS = 300;

    public const CATEGORIES_CACHE_KEY = 'catalog.categories.tree';

    public const CITIES_CACHE_KEY = 'catalog.cities';

    public function categories(): JsonResponse
    {
        $tree = Cache::remember(self::CATEGORIES_CACHE_KEY, self::CACHE_TTL_SECONDS, function (): array {
            $categories = Category::query()
                ->where('is_active', true)
                ->orderBy('sort_order')
                ->orderBy('name_ru')
                ->get();

            // Дерево собираем в памяти (без N+1): только активные категории.
            $byParent = $categories->groupBy(fn (Category $c): string => (string) $c->parent_id);

            $attachChildren = function (Category $category) use (&$attachChildren, $byParent): void {
                $children = $byParent->get((string) $category->id, collect());
                $children->each($attachChildren);
                $category->setRelation('children', $children->values());
            };

            $roots = $categories->whereNull('parent_id')->values();
            $roots->each($attachChildren);

            return CategoryResource::collection($roots)->resolve();
        });

        return response()->json(['data' => $tree]);
    }

    public function cities(): JsonResponse
    {
        $cities = Cache::remember(self::CITIES_CACHE_KEY, self::CACHE_TTL_SECONDS, function (): array {
            return CityResource::collection(
                City::query()->where('is_active', true)->with('districts')->orderBy('name_ru')->get()
            )->resolve();
        });

        return response()->json(['data' => $cities]);
    }
}
