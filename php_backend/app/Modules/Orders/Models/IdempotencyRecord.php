<?php

declare(strict_types=1);

namespace App\Modules\Orders\Models;

use App\Modules\Auth\Models\User;
use App\Support\Concerns\HasVersion7Uuids;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

/**
 * Сохранённый ответ денежного POST. Повтор с тем же ключом и тем же
 * отпечатком тела возвращает эту строку, не выполняя мутацию ещё раз.
 *
 * Ключ уникален в паре с операцией (B-L5c): колонка `operation` появится
 * миграцией интегратора, до неё скоуп задаёт сам ключ хранения.
 */
class IdempotencyRecord extends Model
{
    use HasVersion7Uuids;

    public $timestamps = false;

    protected $fillable = [
        'user_id',
        'idempotency_key',
        'operation',
        'fingerprint',
        'http_status',
        'response_body',
        'created_at',
    ];

    protected function casts(): array
    {
        return [
            'http_status' => 'integer',
            'response_body' => 'array',
            'created_at' => 'datetime',
        ];
    }

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }
}
