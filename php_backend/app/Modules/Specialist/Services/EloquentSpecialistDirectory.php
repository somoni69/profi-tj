<?php

declare(strict_types=1);

namespace App\Modules\Specialist\Services;

use App\Modules\Auth\Models\User;
use App\Modules\Specialist\Contracts\SpecialistDirectory;
use App\Modules\Specialist\Models\SpecialistProfile;
use App\Modules\Specialist\Models\SpecialistService;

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

        $profiles = SpecialistProfile::query()
            ->where('is_available', true)
            ->where('user_id', '!=', $exceptUserId)
            ->whereHas('user', fn ($query) => $query
                ->where('status', 'active')
                ->where('is_specialist_activated', true)
                ->where('city_id', $cityId))
            ->whereIn('user_id', SpecialistService::query()
                ->whereIn('category_id', $categoryIds)
                ->select('user_id'))
            ->with('user')
            ->get();

        $defaultRadius = (int) config('profi.geo.default_radius_km');
        $masters = [];

        foreach ($profiles as $profile) {
            if ($latitude !== null && $longitude !== null) {
                $within = GeoMatching::isWithinRadius(
                    $profile->base_latitude !== null ? (float) $profile->base_latitude : null,
                    $profile->base_longitude !== null ? (float) $profile->base_longitude : null,
                    $latitude,
                    $longitude,
                    (float) ($profile->service_radius_km ?: $defaultRadius),
                );

                if (! $within) {
                    continue;
                }
            }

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
