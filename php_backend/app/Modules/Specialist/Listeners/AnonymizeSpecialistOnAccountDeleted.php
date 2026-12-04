<?php

declare(strict_types=1);

namespace App\Modules\Specialist\Listeners;

use App\Modules\Auth\Events\AccountDeleted;
use App\Modules\Specialist\Models\SpecialistPortfolioItem;
use App\Modules\Specialist\Models\SpecialistProfile;
use App\Modules\Specialist\Models\SpecialistService;
use App\Support\Geo\GeoSchema;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Storage;

/**
 * Обезличивание анкеты мастера удалённого аккаунта (api-contract.md:16).
 *
 * Профиль мастера — ПДн: bio, фото портфолио (public_media, доступны по
 * прямой ссылке), услуги и базовые координаты обезличиваются. Рейтинг и
 * счётчики остаются — это бизнес-данные (как оценка в отзыве).
 */
class AnonymizeSpecialistOnAccountDeleted
{
    public function handle(AccountDeleted $event): void
    {
        $userId = $event->user->id;

        $keys = SpecialistPortfolioItem::query()
            ->where('user_id', $userId)
            ->pluck('s3_key')
            ->all();

        if ($keys !== []) {
            Storage::disk('public_media')->delete($keys);
        }

        SpecialistPortfolioItem::query()->where('user_id', $userId)->delete();

        SpecialistService::query()->where('user_id', $userId)->delete();

        SpecialistProfile::query()->where('user_id', $userId)->update([
            'bio' => null,
            'base_latitude' => null,
            'base_longitude' => null,
            'service_radius_km' => 0,
            'is_verified_passport' => false,
            'is_available' => false,
        ]);

        // PostGIS-точка лежит отдельной колонкой: без её очистки адрес мастера
        // остаётся в БД и продолжает матчиться в гео-ленте.
        if (GeoSchema::isPostgres()) {
            DB::table('specialist_profiles')
                ->where('user_id', $userId)
                ->update(['base_location' => null]);
        }
    }
}
