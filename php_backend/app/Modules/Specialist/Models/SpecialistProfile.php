<?php

declare(strict_types=1);

namespace App\Modules\Specialist\Models;

use App\Modules\Auth\Models\User;
use App\Support\Concerns\HasVersion7Uuids;
use Database\Factories\SpecialistProfileFactory;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

/**
 * Анкета мастера. PK = user_id (1:1 с users).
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

    protected $fillable = [
        'user_id',
        'bio',
        'experience_years',
        'is_verified_passport',
        'rating_avg',
        'reviews_count',
        'completed_orders_count',
        'base_latitude',
        'base_longitude',
        'service_radius_km',
        'is_available',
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
}
