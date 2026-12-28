<?php

declare(strict_types=1);

namespace App\Modules\Specialist\Models;

use App\Modules\Auth\Models\User;
use App\Support\Concerns\HasVersion7Uuids;
use App\Support\Geo\GeoMatching;
use Database\Factories\SpecialistProfileFactory;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

/**
 * Анкета мастера. PK = user_id (1:1 с users).
 * is_verified_passport — бейдж «Проверено», меняет его SpecialistSocialsService.
 * Гео: base_latitude/base_longitude decimal; на pgsql дополнительно base_location GEOGRAPHY.
 */
class SpecialistProfile extends Model
{
    /** @use HasFactory<SpecialistProfileFactory> */
    use HasFactory;

    use HasVersion7Uuids;

    protected $primaryKey = 'user_id';

    public $incrementing = false;

    protected $keyType = 'string';

    /**
     * GEOGRAPHY-колонку нужно синхронизировать с парой координат после
     * сохранения (инвариант «lat/lng ⇒ geography»).
     */
    protected bool $geographySyncPending = false;

    protected $fillable = [
        'user_id',
        'bio',
        'experience_years',
        'rating_avg',
        'reviews_count',
        'completed_orders_count',
        'base_latitude',
        'base_longitude',
        'service_radius_km',
        'is_available',
    ];

    /**
     * Имена в соцсетях клиентам не показываем: видят их сам мастер и админ.
     */
    protected $hidden = [
        'instagram_username',
        'telegram_username',
        'socials_added_at',
        'badge_revoked_at',
        'badge_revoked_reason',
    ];

    protected function casts(): array
    {
        return [
            'experience_years' => 'integer',
            'is_verified_passport' => 'boolean',
            'rating_avg' => 'decimal:2',
            'reviews_count' => 'integer',
            'completed_orders_count' => 'integer',
            'base_latitude' => 'decimal:7',
            'base_longitude' => 'decimal:7',
            'service_radius_km' => 'integer',
            'is_available' => 'boolean',
            'socials_added_at' => 'datetime',
            'badge_revoked_at' => 'datetime',
        ];
    }

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class, 'user_id');
    }

    protected static function newFactory(): SpecialistProfileFactory
    {
        return SpecialistProfileFactory::new();
    }

    /**
     * Инвариант «lat/lng ⇒ geography»: GEOGRAPHY-колонка профиля всегда
     * соответствует паре base_latitude/base_longitude.
     *
     * В saving строки ещё может не существовать (для новой анкеты), поэтому
     * здесь только запоминаем намерение, а саму синхронизацию выполняем в
     * saved. Повторного save() внутри хука нет. На не-pgsql драйверах всё —
     * no-op (guard по драйверу внутри GeoMatching::syncGeographyPoint()).
     */
    protected static function booted(): void
    {
        static::saving(function (self $profile): void {
            $profile->geographySyncPending = $profile->isDirty('base_latitude')
                || $profile->isDirty('base_longitude');
        });

        static::saved(function (self $profile): void {
            if (! $profile->geographySyncPending) {
                return;
            }

            $profile->geographySyncPending = false;

            app(GeoMatching::class)->syncGeographyPoint(
                $profile,
                'base_location',
                $profile->base_latitude !== null ? (float) $profile->base_latitude : null,
                $profile->base_longitude !== null ? (float) $profile->base_longitude : null,
            );
        });
    }
}
