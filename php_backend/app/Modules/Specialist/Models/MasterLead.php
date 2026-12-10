<?php

declare(strict_types=1);

namespace App\Modules\Specialist\Models;

use App\Support\Concerns\HasVersion7Uuids;
use Database\Factories\MasterLeadFactory;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

/**
 * Предрегистрация мастера с SEO-лендинга (форма /master).
 */
class MasterLead extends Model
{
    /** @use HasFactory<MasterLeadFactory> */
    use HasFactory;

    use HasVersion7Uuids;

    protected $fillable = [
        'name',
        'phone',
        'city_slug',
        'category_slug',
        'experience_years',
        'comment',
        'status',
    ];

    protected function casts(): array
    {
        return [
            'experience_years' => 'integer',
        ];
    }

    protected static function newFactory(): MasterLeadFactory
    {
        return MasterLeadFactory::new();
    }
}
