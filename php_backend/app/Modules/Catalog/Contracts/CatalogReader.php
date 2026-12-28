<?php

declare(strict_types=1);

namespace App\Modules\Catalog\Contracts;

use App\Modules\Catalog\DTOs\CategoryPricing;

interface CatalogReader
{
    /**
     * Цены активной конечной категории: новые заказы и отклики.
     */
    public function pricing(string $categoryId): ?CategoryPricing;

    /**
     * Цены конечной категории, даже отключённой: для уже созданных заказов.
     * Отключение категории закрывает новые отклики, но не должно замораживать
     * живой заказ.
     */
    public function pricingForExistingOrder(string $categoryId): ?CategoryPricing;

    /**
     * Сами id, их родители и их дети — только активные категории.
     * Пустой вход — пустой список.
     *
     * @param  list<string>  $categoryIds
     * @return list<string>
     */
    public function withRelatives(array $categoryIds): array;
}
