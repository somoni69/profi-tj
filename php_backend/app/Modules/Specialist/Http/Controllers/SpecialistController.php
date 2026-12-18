<?php

declare(strict_types=1);

namespace App\Modules\Specialist\Http\Controllers;

use App\Modules\Catalog\Contracts\CatalogReader;
use App\Modules\Reviews\Contracts\ReviewFeed;
use App\Modules\Specialist\Http\Resources\SpecialistCardResource;
use App\Modules\Specialist\Http\Resources\SpecialistProfileResource;
use App\Modules\Specialist\Models\SpecialistPortfolioItem;
use App\Modules\Specialist\Models\SpecialistProfile;
use App\Modules\Specialist\Models\SpecialistService;
use App\Support\Geo\GeoMatching;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;
use Illuminate\Support\Str;
use Illuminate\Validation\ValidationException;

/**
 * Публичная витрина мастеров (Guest Mode).
 */
class SpecialistController
{
    public function __construct(
        private readonly GeoMatching $geo,
        private readonly CatalogReader $catalog,
        private readonly ReviewFeed $reviews,
    ) {}

    public function index(Request $request): AnonymousResourceCollection
    {
        $filters = $request->validate([
            'category_id' => ['nullable', 'uuid'],
            'city_id' => ['nullable', 'uuid'],
            'q' => ['nullable', 'string', 'max:120'],
            'sort' => ['nullable', 'in:rating,experience'],
            'lat' => ['nullable', 'numeric', 'between:-90,90', 'required_with:lng'],
            'lng' => ['nullable', 'numeric', 'between:-180,180', 'required_with:lat'],
            'radius_km' => ['nullable', 'numeric', 'min:1', 'max:200'],
        ]);

        // У мастера в схеме нет района (только город + гео-точка), поэтому
        // фильтр по району нечем наполнить. Раньше параметр молча игнорировался
        // и клиент получал неотфильтрованный список — теперь честный 422.
        if ($request->filled('district_id')) {
            throw ValidationException::withMessages([
                'district_id' => 'Фильтр по району не поддерживается: уточните район через lat/lng и radius_km.',
            ]);
        }

        $query = SpecialistProfile::query()
            ->whereHas('user', fn ($q) => $q->where('status', 'active')->where('is_specialist_activated', true))
            ->with('user.city');

        if (! empty($filters['category_id'])) {
            // Категория, её родитель и подкатегории.
            $categoryIds = $this->catalog->withRelatives([$filters['category_id']]);

            $query->whereIn('user_id', SpecialistService::query()
                ->whereIn('category_id', $categoryIds)
                ->select('user_id'));
        }

        if (! empty($filters['city_id'])) {
            $query->whereHas('user', fn ($q) => $q->where('city_id', $filters['city_id']));
        }

        // Район уточняется гео-фильтром lat/lng + radius_km.

        if (! empty($filters['q'])) {
            $like = '%'.str_replace(['%', '_'], ['\%', '\_'], $filters['q']).'%';

            // Поиск не зависит от регистра. Обычный LIKE на PostgreSQL
            // регистр учитывает (а на SQLite — нет, только для ASCII), поэтому
            // мастер «Сантехник» не находился по запросу «сантехник».
            // whereLike(caseSensitive: false) даёт ILIKE на PostgreSQL и LIKE
            // на SQLite — поведение одинаковое на обоих драйверах.
            $query->where(function ($q) use ($like): void {
                $q->whereLike('bio', $like, caseSensitive: false)
                    ->orWhereHas('user', fn ($u) => $u->whereLike('name', $like, caseSensitive: false));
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
        // Не-UUID отсекаем до БД: на PostgreSQL сравнение uuid-колонки с
        // невалидной строкой даёт SQLSTATE 22P02 (500 + шум в логах).
        abort_unless(Str::isUuid($userId), 404);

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

        return (new SpecialistProfileResource(
            $profile,
            $this->reviews->latestForSpecialist($userId),
        ))->response();
    }
}
