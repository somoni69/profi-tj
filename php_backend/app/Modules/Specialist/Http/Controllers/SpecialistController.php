<?php

declare(strict_types=1);

namespace App\Modules\Specialist\Http\Controllers;

use App\Modules\Catalog\Models\Category;
use App\Modules\Reviews\Models\Review;
use App\Modules\Specialist\Http\Resources\SpecialistCardResource;
use App\Modules\Specialist\Http\Resources\SpecialistProfileResource;
use App\Modules\Specialist\Models\SpecialistPortfolioItem;
use App\Modules\Specialist\Models\SpecialistProfile;
use App\Modules\Specialist\Models\SpecialistService;
use App\Modules\Specialist\Services\GeoMatching;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;

/**
 * Публичная витрина мастеров (Guest Mode).
 */
class SpecialistController
{
    public function __construct(private readonly GeoMatching $geo) {}

    public function index(Request $request): AnonymousResourceCollection
    {
        $filters = $request->validate([
            'category_id' => ['nullable', 'uuid'],
            'city_id' => ['nullable', 'uuid'],
            'district_id' => ['nullable', 'uuid'],
            'q' => ['nullable', 'string', 'max:120'],
            'sort' => ['nullable', 'in:rating,experience'],
            'lat' => ['nullable', 'numeric', 'between:-90,90', 'required_with:lng'],
            'lng' => ['nullable', 'numeric', 'between:-180,180', 'required_with:lat'],
            'radius_km' => ['nullable', 'numeric', 'min:1', 'max:200'],
        ]);

        $query = SpecialistProfile::query()
            ->whereHas('user', fn ($q) => $q->where('status', 'active')->where('is_specialist_activated', true))
            ->with('user.city');

        if (! empty($filters['category_id'])) {
            // Категория или её подкатегории (выбор корня показывает всех мастеров ветки).
            $categoryIds = Category::query()
                ->where('id', $filters['category_id'])
                ->orWhere('parent_id', $filters['category_id'])
                ->pluck('id');

            $query->whereIn('user_id', SpecialistService::query()
                ->whereIn('category_id', $categoryIds)
                ->select('user_id'));
        }

        if (! empty($filters['city_id'])) {
            $query->whereHas('user', fn ($q) => $q->where('city_id', $filters['city_id']));
        }

        // district_id: в схеме у мастера нет района (только город + гео-точка),
        // район уточняется гео-фильтром lat/lng. Параметр принимается, no-op.

        if (! empty($filters['q'])) {
            $like = '%'.str_replace(['%', '_'], ['\%', '\_'], $filters['q']).'%';
            $query->where(function ($q) use ($like): void {
                $q->where('bio', 'like', $like)
                    ->orWhereHas('user', fn ($u) => $u->where('name', 'like', $like));
            });
        }

        $hasGeo = isset($filters['lat'], $filters['lng']);
        if ($hasGeo) {
            $this->geo->scopeWithinRadius(
                $query,
                (float) $filters['lat'],
                (float) $filters['lng'],
                (float) ($filters['radius_km'] ?? config('profi.geo.default_radius_km')),
                'base_latitude',
                'base_longitude',
                'base_location',
            );
        }

        match ($filters['sort'] ?? null) {
            'experience' => $query->orderByDesc('experience_years'),
            'rating' => $query->orderByDesc('rating_avg')->orderByDesc('reviews_count'),
            default => $hasGeo
                ? $query->orderBy('distance_km')
                : $query->orderByDesc('rating_avg')->orderByDesc('reviews_count'),
        };

        $paginator = $query->orderByDesc('created_at')->paginate(20)->withQueryString();

        SpecialistCardResource::attachServices($paginator->getCollection());

        return SpecialistCardResource::collection($paginator);
    }

    public function show(string $userId): JsonResponse
    {
        $profile = SpecialistProfile::query()
            ->where('user_id', $userId)
            ->whereHas('user', fn ($q) => $q->where('status', 'active')->where('is_specialist_activated', true))
            ->with('user.city')
            ->firstOrFail();

        $profile->setRelation('services', SpecialistService::query()
            ->with('category')
            ->where('user_id', $userId)->orderBy('created_at')->get());

        $profile->setRelation('portfolio', SpecialistPortfolioItem::query()
            ->where('user_id', $userId)->orderBy('sort_order')->get());

        // Публичная витрина: последние отзывы (модель Reviews допустима для чтения).
        $profile->setRelation('reviews', Review::query()
            ->where('specialist_id', $userId)
            ->with('client')
            ->latest()
            ->limit(10)
            ->get());

        return (new SpecialistProfileResource($profile))->response();
    }
}