<?php

declare(strict_types=1);

namespace App\Modules\Specialist\Services;

use App\Modules\Specialist\Contracts\SpecialistDirectory;
use App\Modules\Specialist\Models\SpecialistProfile;
use App\Modules\Specialist\Models\SpecialistService;
use App\Support\Geo\GeoMatching;

class EloquentSpecialistDirectory implements SpecialistDirectory
{
    public function mastersToNotify(
        string $cityId,
        string $exceptUserId,
        array $categoryIds,
        ?float $latitude,
        ?float $longitude,
    ): array {
        if ($categoryIds === []) {
            return [];
        }

        $query = SpecialistProfile::query()
            ->where('is_available', true)
            ->where('user_id', '!=', $exceptUserId)
            ->whereHas('user', fn ($userQuery) => $userQuery
                ->where('status', 'active')
                ->where('is_specialist_activated', true)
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

        $masters = [];

        foreach ($query->with('user')->get() as $profile) {
            if ($profile->user !== null) {
                $masters[] = $profile->user;
            }
        }

        return $masters;
    }

    public function serviceCategoryIds(string $userId): array
    {
        return SpecialistService::query()
            ->where('user_id', $userId)
            ->pluck('category_id')
            ->all();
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
