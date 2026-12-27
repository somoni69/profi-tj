<?php

declare(strict_types=1);

namespace App\Modules\Reviews\Contracts;

interface ReviewFeed
{
    /**
     * Последние отзывы мастера для публичной витрины.
     *
     * @return list<array{id: string, rating: int, comment: string|null, client_name: string, created_at: string|null}>
     */
    public function latestForSpecialist(string $specialistId, int $limit = 10): array;

    /**
     * Оставлен ли отзыв по заказу.
     */
    public function existsForOrder(string $orderId): bool;
}
