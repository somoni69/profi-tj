<?php

declare(strict_types=1);

namespace App\Modules\Reviews\Services;

use App\Modules\Reviews\Contracts\ReviewFeed;
use App\Modules\Reviews\Models\Review;

class EloquentReviewFeed implements ReviewFeed
{
    public function existsForOrder(string $orderId): bool
    {
        return Review::query()->where('order_id', $orderId)->exists();
    }

    public function latestForSpecialist(string $specialistId, int $limit = 10): array
    {
        return Review::query()
            ->where('specialist_id', $specialistId)
            ->whereNull('hidden_at')
            ->with('client:id,name')
            ->latest()
            ->limit($limit)
            ->get()
            ->map(fn (Review $review): array => [
                'id' => $review->id,
                'rating' => (int) $review->rating,
                'comment' => $review->comment,
                'client_name' => $review->client?->name ?? 'Удалённый аккаунт',
                'created_at' => $review->created_at?->toIso8601String(),
            ])
            ->values()
            ->all();
    }
}
