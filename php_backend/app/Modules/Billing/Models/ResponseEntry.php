<?php

declare(strict_types=1);

namespace App\Modules\Billing\Models;

use App\Support\Concerns\HasVersion7Uuids;
use Illuminate\Database\Eloquent\Model;

/**
 * Строка истории откликов. Не изменяется и не удаляется.
 */
class ResponseEntry extends Model
{
    use HasVersion7Uuids;

    public const UPDATED_AT = null;

    protected $fillable = ['user_id', 'delta', 'balance_after', 'purchase_id', 'order_id'];

    protected function casts(): array
    {
        return ['delta' => 'integer', 'balance_after' => 'integer'];
    }
}
