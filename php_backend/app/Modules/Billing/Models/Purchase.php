<?php

declare(strict_types=1);

namespace App\Modules\Billing\Models;

use App\Enums\PurchaseKind;
use App\Enums\PurchaseStatus;
use App\Modules\Auth\Models\User;
use App\Support\Concerns\HasVersion7Uuids;
use Database\Factories\PurchaseFactory;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

/**
 * Заявка на оплату. Деньги приходят переводом, оплату подтверждает оператор.
 */
class Purchase extends Model
{
    /** @use HasFactory<PurchaseFactory> */
    use HasFactory;

    use HasVersion7Uuids;

    protected $fillable = [
        'user_id',
        'kind',
        'plan_code',
        'specialist_id',
        'amount_tjs',
        'responses',
        'period_days',
        'comment',
        'status',
        'reject_reason',
        'decided_by',
        'decided_at',
    ];

    protected function casts(): array
    {
        return [
            'kind' => PurchaseKind::class,
            'status' => PurchaseStatus::class,
            'amount_tjs' => 'decimal:2',
            'responses' => 'integer',
            'period_days' => 'integer',
            'decided_at' => 'datetime',
        ];
    }

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }

    public function specialist(): BelongsTo
    {
        return $this->belongsTo(User::class, 'specialist_id');
    }

    protected static function newFactory(): PurchaseFactory
    {
        return PurchaseFactory::new();
    }
}
