<?php

declare(strict_types=1);

namespace App\Modules\Catalog\Console;

use App\Modules\Catalog\Models\Category;
use App\Modules\Catalog\Models\City;
use App\Modules\Catalog\Models\District;
use Illuminate\Console\Command;

/**
 * Экспорт каталога (города + дерево категорий) в JSON — единый источник
 * правды для контрактного теста веб-лендинга (fixture backend-catalog.json).
 */
class ExportCatalogCommand extends Command
{
    protected $signature = 'catalog:export {path? : Файл для JSON (по умолчанию stdout)}';

    protected $description = 'Экспорт каталога для контрактных тестов веба';

    public function handle(): int
    {
        $cities = City::query()
            ->where('is_active', true)
            ->orderBy('id')
            ->with('districts')
            ->get()
            ->map(fn (City $city): array => [
                'slug' => $city->slug,
                'name_ru' => $city->name_ru,
                'name_tg' => $city->name_tg,
                'center_lat' => $city->center_lat,
                'center_lng' => $city->center_lng,
                'districts' => $city->districts
                    ->map(fn (District $district): array => [
                        'name_ru' => $district->name_ru,
                        'name_tg' => $district->name_tg,
                    ])->values()->all(),
            ])->values()->all();

        $categories = Category::query()
            ->whereNull('parent_id')
            ->where('is_active', true)
            ->orderBy('sort_order')
            ->get()
            ->map(fn (Category $root): array => $this->categoryNode($root))
            ->values()->all();

        $json = json_encode(
            ['cities' => $cities, 'categories' => $categories],
            JSON_PRETTY_PRINT | JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES,
        );

        $path = $this->argument('path');

        if ($path === null) {
            $this->line($json);
        } else {
            file_put_contents($path, $json."\n");
            $this->info("Каталог экспортирован: {$path}");
        }

        return self::SUCCESS;
    }

    /**
     * @return array<string, mixed>
     */
    private function categoryNode(Category $category): array
    {
        return [
            'slug' => $category->slug,
            'name_ru' => $category->name_ru,
            'name_tg' => $category->name_tg,
            'lead_price_tjs' => $category->lead_price_tjs,
            'contact_open_price_tjs' => $category->contact_open_price_tjs,
            'children' => $category->children
                ->map(fn (Category $child): array => $this->categoryNode($child))
                ->values()->all(),
        ];
    }
}