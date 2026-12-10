<?php

declare(strict_types=1);

namespace App\Modules\Catalog\Models;

use App\Support\Concerns\HasVersion7Uuids;
use Database\Factories\CategoryFactory;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;

class Category extends Model
{
    /** @use HasFactory<CategoryFactory> */
    use HasFactory;

    use HasVersion7Uuids;

    protected $fillable = [
        'parent_id',
        'slug',
        'name_ru',
        'name_tg',
        'icon_svg',
        'lead_price_tjs',
        'contact_open_price_tjs',
        'sort_order',
        'is_active',
    ];

    protected function casts(): array
    {
        return [
            'lead_price_tjs' => 'decimal:2',
            'contact_open_price_tjs' => 'decimal:2',
            'sort_order' => 'integer',
            'is_active' => 'boolean',
        ];
    }

    public function parent(): BelongsTo
    {
        return $this->belongsTo(self::class, 'parent_id');
    }

    public function children(): HasMany
    {
        return $this->hasMany(self::class, 'parent_id')->orderBy('sort_order');
    }

    protected static function newFactory(): CategoryFactory
    {
        return CategoryFactory::new();
    }
}
