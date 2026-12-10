<?php

declare(strict_types=1);

namespace App\Modules\Specialist\Models;

use App\Modules\Auth\Models\User;
use App\Support\Concerns\HasVersion7Uuids;
use Database\Factories\SpecialistPortfolioItemFactory;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

/**
 * Фото портфолио мастера (бакет public_media, доступ по s3_key).
 */
class SpecialistPortfolioItem extends Model
{
    /** @use HasFactory<SpecialistPortfolioItemFactory> */
    use HasFactory;

    use HasVersion7Uuids;

    protected $table = 'specialist_portfolio';

    protected $fillable = [
        'user_id',
        's3_key',
        'sort_order',
    ];

    protected function casts(): array
    {
        return [
            'sort_order' => 'integer',
        ];
    }

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class, 'user_id');
    }

    protected static function newFactory(): SpecialistPortfolioItemFactory
    {
        return SpecialistPortfolioItemFactory::new();
    }
}
