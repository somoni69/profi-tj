<?php

declare(strict_types=1);

namespace App\Modules\Catalog\Contracts;

use App\Modules\Catalog\DTOs\CategoryInfo;

interface CatalogReader
{
    /**
     * Активная конечная категория: в ней принимаются отклики.
     */
    public function acceptsOrders(string $categoryId): bool;

    /**
     * Название и родитель активной конечной категории.
     */
    public function info(string $categoryId): ?CategoryInfo;

    /**
     * Сами id, их родители и их дети — только активные категории.
     * Пустой вход — пустой список.
     *
     * @param  list<string>  $categoryIds
     * @return list<string>
     */
    public function withRelatives(array $categoryIds): array;
}
