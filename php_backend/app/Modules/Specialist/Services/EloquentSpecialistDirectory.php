<?php

declare(strict_types=1);

namespace App\Modules\Specialist\Services;

use App\Modules\Auth\Models\User;
use App\Modules\Specialist\Contracts\SpecialistDirectory;
use App\Modules\Specialist\Models\SpecialistProfile;
use App\Modules\Specialist\Models\SpecialistService;
use App\Support\Geo\GeoMatching;
use Illuminate\Support\LazyCollection;

class EloquentSpecialistDirectory implements SpecialistDirectory
{
    public function mastersToNotify(
        string $cityId,
        string $exceptUserId,
        array $categoryIds,
        ?float $latitude,
        ?float $longitude,
    ): LazyCollection {
        if ($categoryIds === []) {
            return LazyCollection::make([]);
        }

        $query = SpecialistProfile::query()
            ->published()
            ->where('is_available', true)
            ->where('user_id', '!=', $exceptUserId)
            ->whereHas('user', fn ($userQuery) => $userQuery
                ->where('city_id', $cityId))
            ->whereIn('user_id', SpecialistService::query()
                ->whereIn('category_id', $categoryIds)
                ->select('user_id'));

        if ($latitude !== null && $longitude !== null) {
            // Радиус подбора считает сама СУБД: у каждого мастера свой
            // service_radius_km, профиль без координат в выборку не попадает.
            app(GeoMatching::class)->scopeWithinOwnRadius(
                $query,
                $latitude,
                $longitude,
                'base_latitude',
                'base_longitude',
                'service_radius_km',
                'base_location',
            );
        }

        // Потоковая выборка чанками по PK (user_id): всех мастеров в память
        // разом не грузим — потребитель (MatchSpecialistsJob) обрабатывает
        // и отпускает по одному.
        /** @return LazyCollection<int, User> */
        return $query->with('user')
            ->lazyById(500)
            ->map(fn (SpecialistProfile $profile) => $profile->user)
            ->filter(fn ($user): bool => $user !== null)
            ->values();
    }

    public function serviceCategoryIds(string $userId): array
    {
        return SpecialistService::query()
            ->where('user_id', $userId)
            ->pluck('category_id')
            ->all();
    }

    public function isPublished(string $userId): bool
    {
        return SpecialistProfile::query()->whereKey($userId)->published()->exists();
    }

    public function incrementCompletedOrders(string $userId): void
    {
        $profile = SpecialistProfile::query()->firstOrCreate(
            ['user_id' => $userId],
            ['service_radius_km' => (int) config('profi.geo.default_radius_km')],
        );
        $profile->increment('completed_orders_count');
    }
}
