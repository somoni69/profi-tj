<?php

declare(strict_types=1);

namespace App\Modules\Specialist\Contracts;

use App\Modules\Auth\Models\User;
use Illuminate\Support\LazyCollection;

interface SpecialistDirectory
{
    /**
     * Активные мастера города с услугой из списка категорий, внутри радиуса.
     * Координаты заказа null — фильтр только по городу.
     *
     * Потоковая выборка (lazyById): потребитель не держит всех мастеров
     * в памяти разом.
     *
     * @param  list<string>  $categoryIds
     * @return LazyCollection<int, User>
     */
    public function mastersToNotify(
        string $cityId,
        string $exceptUserId,
        array $categoryIds,
        ?float $latitude,
        ?float $longitude,
    ): LazyCollection;

    /**
     * Категории услуг мастера.
     *
     * @return list<string>
     */
    public function serviceCategoryIds(string $userId): array;

    /**
     * Анкета одобрена и мастер активен: его видят клиенты, он может откликаться.
     */
    public function isPublished(string $userId): bool;

    public function incrementCompletedOrders(string $userId): void;
}
