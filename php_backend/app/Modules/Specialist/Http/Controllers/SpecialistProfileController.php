<?php

declare(strict_types=1);

namespace App\Modules\Specialist\Http\Controllers;

use App\Modules\Specialist\Http\Requests\UpdateSpecialistProfileRequest;
use App\Modules\Specialist\Http\Resources\SpecialistProfileResource;
use App\Modules\Specialist\Models\SpecialistPortfolioItem;
use App\Modules\Specialist\Models\SpecialistProfile;
use App\Modules\Specialist\Models\SpecialistService;
use App\Support\Geo\GeoMatching;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

/**
 * Управление своей анкетой мастера (auth specialist).
 */
class SpecialistProfileController
{
    public function __construct(private readonly GeoMatching $geo) {}

    public function show(Request $request): JsonResponse
    {
        $user = $request->user();
        abort_unless($user->is_specialist_activated, 403, 'Доступно только активированному мастеру.');

        $profile = $this->profileWithRelations($user->id);

        return (new SpecialistProfileResource($profile))->response();
    }

    public function update(UpdateSpecialistProfileRequest $request): JsonResponse
    {
        $user = $request->user();
        abort_unless($user->is_specialist_activated, 403, 'Доступно только активированному мастеру.');

        $data = $request->validated();

        $profile = SpecialistProfile::query()->firstOrCreate(
            ['user_id' => $user->id],
            ['service_radius_km' => (int) config('profi.geo.default_radius_km')],
        );

        // firstOrCreate не подтягивает DB-defaults (experience_years NOT NULL и т.п.)
        $profile->refresh();

        $profile->fill([
            // Пустая строка приходит как null (ConvertEmptyStringsToNull): через ??
            // мастер не мог стереть описание.
            'bio' => array_key_exists('bio', $data) ? $data['bio'] : $profile->bio,
            'experience_years' => $data['experience_years'] ?? $profile->experience_years,
            'base_latitude' => $data['base_latitude'] ?? $profile->base_latitude,
            'base_longitude' => $data['base_longitude'] ?? $profile->base_longitude,
            'service_radius_km' => $data['service_radius_km'] ?? $profile->service_radius_km,
            'is_available' => $data['is_available'] ?? $profile->is_available,
        ]);

        // Мастер исправил отклонённую анкету: она снова ждёт проверки.
        $profile->forceFill(['declined_at' => null, 'decline_reason' => null])->save();

        if (array_key_exists('city_id', $data)) {
            $user->forceFill(['city_id' => $data['city_id']])->save();
        }

        // PostGIS: синхронизируем base_location с парой lat/lng (только pgsql).
        $this->geo->syncGeographyPoint(
            $profile,
            'base_location',
            $profile->base_latitude !== null ? (float) $profile->base_latitude : null,
            $profile->base_longitude !== null ? (float) $profile->base_longitude : null,
        );

        return (new SpecialistProfileResource($this->profileWithRelations($user->id)))->response();
    }

    private function profileWithRelations(string $userId): SpecialistProfile
    {
        $profile = SpecialistProfile::query()
            ->where('user_id', $userId)
            ->with('user.city')
            ->firstOrFail();

        $profile->setRelation('services', SpecialistService::query()
            ->where('user_id', $userId)->with('category')->orderBy('created_at')->get());
        $profile->setRelation('portfolio', SpecialistPortfolioItem::query()
            ->where('user_id', $userId)->orderBy('sort_order')->get());
        $profile->setRelation('reviews', collect());

        return $profile;
    }
}
