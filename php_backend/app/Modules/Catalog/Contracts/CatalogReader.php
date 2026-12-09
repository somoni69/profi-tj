<?php

declare(strict_types=1);

namespace App\Modules\Catalog\Contracts;

use App\Modules\Catalog\DTOs\CategoryPricing;

interface CatalogReader
{
    public function pricing(string $categoryId): ?CategoryPricing;

    /**
     * Сами id, их родители и их дети — только активные категории.
     * Пустой вход — пустой список.
     *
     * @param  list<string>  $categoryIds
     * @return list<string>
     */
    public function withRelatives(array $categoryIds): array;
}
