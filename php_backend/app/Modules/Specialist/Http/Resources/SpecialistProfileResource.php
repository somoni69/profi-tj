<?php

declare(strict_types=1);

namespace App\Modules\Specialist\Http\Resources;

use App\Modules\Reviews\Models\Review;
use App\Modules\Specialist\Models\SpecialistPortfolioItem;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;
use Illuminate\Support\Facades\Storage;

/**
 * Полный профиль мастера: карточка + услуги (полные) + портфолио + отзывы.
 * Relations services/portfolio/reviews навешиваются контроллером.
 */
class SpecialistProfileResource extends JsonResource
{
    /**
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        $card = (new SpecialistCardResource($this->resource))->resolve($request);

        // В полном профиле услуги — с id/comment (управление прайсом).
        $card['services'] = SpecialistServiceResource::collection(
            $this->resource->relationLoaded('services') ? $this->resource->services : collect()
        )->resolve($request);

        $card['service_radius_km'] = $this->resource->service_radius_km;

        // Точка выезда — дом мастера. Публичная витрина её не отдаёт:
        // по lat/lng можно найти адрес. Свои координаты видит только владелец.
        if ($request->user()?->id === $this->resource->user_id) {
            $card['base_latitude'] = $this->resource->base_latitude !== null ? (float) $this->resource->base_latitude : null;
            $card['base_longitude'] = $this->resource->base_longitude !== null ? (float) $this->resource->base_longitude : null;
        }

        $card['portfolio'] = collect(
            $this->resource->relationLoaded('portfolio') ? $this->resource->portfolio : []
        )->map(fn (SpecialistPortfolioItem $item): array => [
            'id' => $item->id,
            'url' => Storage::disk('public_media')->url($item->s3_key),
        ])->values()->all();

        $card['reviews'] = collect(
            $this->resource->relationLoaded('reviews') ? $this->resource->reviews : []
        )->map(fn (Review $review): array => [
            'id' => $review->id,
            'rating' => $review->rating,
            'comment' => $review->comment,
            'client_name' => $review->client?->name ?? 'Удалённый аккаунт',
            'created_at' => $review->created_at?->toIso8601String(),
        ])->values()->all();

        return $card;
    }
}
