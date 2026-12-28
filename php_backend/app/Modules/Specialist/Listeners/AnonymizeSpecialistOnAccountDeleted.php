<?php

declare(strict_types=1);

namespace App\Modules\Specialist\Listeners;

use App\Modules\Auth\Events\AccountDeleted;
use App\Modules\Specialist\Models\SpecialistPortfolioItem;
use App\Modules\Specialist\Models\SpecialistProfile;
use App\Modules\Specialist\Models\SpecialistService;
use App\Support\Geo\GeoSchema;
use App\Support\Media\StoredFiles;
use Illuminate\Support\Facades\DB;

/**
 * Обезличивание анкеты мастера удалённого аккаунта (api-contract.md:16).
 *
 * Профиль мастера — ПДн: bio, Instagram и Telegram, фото портфолио
 * (public_media, доступны по прямой ссылке), услуги и базовые координаты
 * обезличиваются. Рейтинг и счётчики остаются — это бизнес-данные (как оценка
 * в отзыве).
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

        // Слушатель идёт первым: исключение из диска оборвало бы KYC,
        // отмену заказов и закрытие кошелька. StoredFiles их не бросает.
        StoredFiles::delete('public_media', $keys);

        SpecialistPortfolioItem::query()->where('user_id', $userId)->delete();

        SpecialistService::query()->where('user_id', $userId)->delete();

        SpecialistProfile::query()->where('user_id', $userId)->update([
            'bio' => null,
            'base_latitude' => null,
            'base_longitude' => null,
            'service_radius_km' => 0,
            'is_verified_passport' => false,
            'instagram_username' => null,
            'telegram_username' => null,
            'socials_added_at' => null,
            'badge_revoked_at' => null,
            'badge_revoked_reason' => null,
            'approved_at' => null,
            'declined_at' => null,
            'decline_reason' => null,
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
