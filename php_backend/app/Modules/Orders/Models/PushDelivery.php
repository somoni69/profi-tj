<?php

declare(strict_types=1);

namespace App\Modules\Orders\Models;

use App\Modules\Auth\Models\User;
use App\Support\Concerns\HasVersion7Uuids;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

/**
 * Учёт доставки push. Строка на одну доставку: dedupe_key уникален.
 *
 * status = sent — push ушёл, повторная отправка по этому ключу запрещена;
 * status = pending — отправка не завершилась, разрешён ретрай (attempts растёт).
 */
class PushDelivery extends Model
{
    use HasVersion7Uuids;

    /** Отправка начата, но результат неизвестен (ретрай разрешён). */
    public const STATUS_PENDING = 'pending';

    /** Push доставлен — повторная отправка запрещена. */
    public const STATUS_SENT = 'sent';

    protected $fillable = [
        'dedupe_key',
        'user_id',
        'type',
        'status',
        'attempts',
        'sent_at',
    ];

    protected function casts(): array
    {
        return [
            'status' => 'string',
            'attempts' => 'integer',
            'sent_at' => 'datetime',
            'created_at' => 'datetime',
            'updated_at' => 'datetime',
        ];
    }

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }
}
