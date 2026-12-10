<?php

declare(strict_types=1);

namespace App\Modules\Catalog\Models;

use App\Support\Concerns\HasVersion7Uuids;
use Database\Factories\DistrictFactory;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class District extends Model
{
    /** @use HasFactory<DistrictFactory> */
    use HasFactory;

    use HasVersion7Uuids;

    protected $fillable = [
        'city_id',
        'name_ru',
        'name_tg',
    ];

    public function city(): BelongsTo
    {
        return $this->belongsTo(City::class);
    }

    protected static function newFactory(): DistrictFactory
    {
        return DistrictFactory::new();
    }
}
