<?php

declare(strict_types=1);

namespace App\Support\Admin;

use App\Modules\Auth\Models\User;
use App\Support\Concerns\HasVersion7Uuids;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

/**
 * Строка журнала действий администраторов (append-only).
 *
 * Записи не обновляются и не удаляются: журнал — доказательство того, что
 * действие модерации было и кем оно было сделано. updated_at нет — только
 * created_at. actor_id обнуляется при удалении аккаунта админа (FK
 * nullOnDelete), actor_name хранит снимок имени на момент действия.
 */
class AdminAction extends Model
{
    use HasVersion7Uuids;

    public $timestamps = false;

    protected $fillable = [
        'actor_id',
        'actor_name',
        'action',
        'target_type',
        'target_id',
        'meta',
    ];

    protected function casts(): array
    {
        return [
            'meta' => 'array',
            'created_at' => 'datetime',
        ];
    }

    public function actor(): BelongsTo
    {
        return $this->belongsTo(User::class, 'actor_id');
    }
}
