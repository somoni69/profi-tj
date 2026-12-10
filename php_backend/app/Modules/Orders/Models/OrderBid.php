<?php

declare(strict_types=1);

namespace App\Modules\Orders\Models;

use App\Enums\BidStatus;
use App\Modules\Auth\Models\User;
use App\Modules\Billing\Models\WalletTransaction;
use App\Support\Concerns\HasVersion7Uuids;
use Database\Factories\OrderBidFactory;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

/**
 * Платный отклик мастера на заказ. UNIQUE(order_id, specialist_id).
 */
class OrderBid extends Model
{
    /** @use HasFactory<OrderBidFactory> */
    use HasFactory;

    use HasVersion7Uuids;

    protected $fillable = [
        'order_id',
        'specialist_id',
        'proposed_price_tjs',
        'message',
        'paid_amount_tjs',
        'wallet_transaction_id',
        'status',
    ];

    protected function casts(): array
    {
        return [
            'proposed_price_tjs' => 'decimal:2',
            'paid_amount_tjs' => 'decimal:2',
            'status' => BidStatus::class,
        ];
    }

    public function order(): BelongsTo
    {
        return $this->belongsTo(Order::class);
    }

    public function specialist(): BelongsTo
    {
        return $this->belongsTo(User::class, 'specialist_id');
    }

    public function walletTransaction(): BelongsTo
    {
        return $this->belongsTo(WalletTransaction::class);
    }

    protected static function newFactory(): OrderBidFactory
    {
        return OrderBidFactory::new();
    }
}
