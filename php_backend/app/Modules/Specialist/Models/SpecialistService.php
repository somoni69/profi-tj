<?php

declare(strict_types=1);

namespace App\Modules\Specialist\Models;

use App\Enums\PriceUnit;
use App\Modules\Auth\Models\User;
use App\Modules\Catalog\Models\Category;
use App\Support\Concerns\HasVersion7Uuids;
use Database\Factories\SpecialistServiceFactory;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class SpecialistService extends Model
{
    /** @use HasFactory<SpecialistServiceFactory> */
    use HasFactory;

    use HasVersion7Uuids;

    protected $fillable = [
        'user_id',
        'category_id',
        'price_from_tjs',
        'price_unit',
        'comment',
    ];

    protected function casts(): array
    {
        return [
            'price_from_tjs' => 'decimal:2',
            'price_unit' => PriceUnit::class,
        ];
    }

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class, 'user_id');
    }

    public function category(): BelongsTo
    {
        return $this->belongsTo(Category::class);
    }

    protected static function newFactory(): SpecialistServiceFactory
    {
        return SpecialistServiceFactory::new();
    }
}
