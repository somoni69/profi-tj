<?php

declare(strict_types=1);

namespace App\Modules\Specialist\Http\Resources;

use App\Modules\Specialist\Models\SpecialistProfile;
use App\Modules\Specialist\Models\SpecialistService;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;
use Illuminate\Support\Collection;

/**
 * Карточка мастера в публичном списке (docs/api-contract.md §Specialist).
 * Ресурс получает SpecialistProfile; id = user_id.
 */
class SpecialistCardResource extends JsonResource
{
    /**
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        $user = $this->resource->user;

        $data = [
            'id' => $this->resource->user_id,
            'name' => $user?->name ?? 'Удалённый аккаунт',
            'avatar_url' => $user?->avatar_url,
            'bio' => $this->resource->bio,
            'experience_years' => $this->resource->experience_years,
            'is_verified_passport' => $this->resource->is_verified_passport,
            'rating_avg' => $this->resource->rating_avg,
            'reviews_count' => $this->resource->reviews_count,
            'completed_orders_count' => $this->resource->completed_orders_count,
            'is_available' => $this->resource->is_available,
            'city' => $user?->city !== null ? [
                'id' => $user->city->id,
                'slug' => $user->city->slug,
                'name_ru' => $user->city->name_ru,
                'name_tg' => $user->city->name_tg,
            ] : null,
            'services' => collect($this->resource->relationLoaded('services') ? $this->resource->services : [])
                ->map(fn (SpecialistService $service): array => [
                    'category_id' => $service->category_id,
                    'category_slug' => $service->category?->slug,
                    'price_from_tjs' => $service->price_from_tjs,
                    'price_unit' => $service->price_unit->value,
                ])->values()->all(),
        ];

        // distance_km — только когда запрос был с lat/lng (гео-фильтр).
        if ($this->resource->distance_km !== null) {
            // Целые километры: точность до 10 м позволяет вычислить дом сеткой запросов.
            $data['distance_km'] = (int) round((float) $this->resource->distance_km);
        }

        return $data;
    }

    /**
     * Подгрузить услуги мастеров одним запросом (у SpecialistProfile нет
     * relation services — модель ядра, связь через user_id).
     *
     * @param  Collection<int, SpecialistProfile>  $profiles
     */
    public static function attachServices(Collection $profiles): void
    {
        if ($profiles->isEmpty()) {
            return;
        }

        $services = SpecialistService::query()
            ->with('category')
            ->whereIn('user_id', $profiles->pluck('user_id'))
            ->orderBy('created_at')
            ->get()
            ->groupBy('user_id');

        foreach ($profiles as $profile) {
            $profile->setRelation('services', $services->get($profile->user_id, collect())->values());
        }
    }
}
