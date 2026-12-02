<?php

declare(strict_types=1);

namespace App\Modules\Specialist\Contracts;

use App\Modules\Auth\Models\User;

interface SpecialistDirectory
{
    /**
     * Активные мастера города с услугой из списка категорий, внутри радиуса.
     * Координаты заказа null — фильтр только по городу.
     *
     * @param  list<string>  $categoryIds
     * @return list<User>
     */
    public function mastersToNotify(
        string $cityId,
        string $exceptUserId,
        array $categoryIds,
        ?float $latitude,
        ?float $longitude,
    ): array;

    /**
     * Категории услуг мастера.
     *
     * @return list<string>
     */
    public function serviceCategoryIds(string $userId): array;

    public function incrementCompletedOrders(string $userId): void;
}
