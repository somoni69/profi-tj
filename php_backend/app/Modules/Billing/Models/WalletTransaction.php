<?php

declare(strict_types=1);

namespace App\Modules\Billing\Models;

use App\Enums\BalanceType;
use App\Enums\WalletTransactionType;
use App\Modules\Auth\Models\User;
use App\Support\Concerns\HasVersion7Uuids;
use Database\Factories\WalletTransactionFactory;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use RuntimeException;

/**
 * НЕИЗМЕНЯЕМЫЙ финансовый ledger.
 *
 * Только INSERT (created_at выставляется автоматически). UPDATE и DELETE
 * запрещены на уровне модели — любое движение средств оформляется новой
 * строкой внутри DB::transaction + lockForUpdate в WalletService.
 */
class WalletTransaction extends Model
{
    /** @use HasFactory<WalletTransactionFactory> */
    use HasFactory;

    use HasVersion7Uuids;

    public $timestamps = false;

    protected $fillable = [
        'user_id',
        'type',
        'amount_tjs',
        'balance_type',
        'balance_after_tjs',
        'reference_type',
        'reference_id',
        'description',
    ];

    protected function casts(): array
    {
        return [
            'type' => WalletTransactionType::class,
            'amount_tjs' => 'decimal:2',
            'balance_type' => BalanceType::class,
            'balance_after_tjs' => 'decimal:2',
            'created_at' => 'datetime',
        ];
    }

    protected static function booted(): void
    {
        static::creating(function (self $transaction): void {
            $transaction->created_at ??= now();
        });

        static::updating(function (): void {
            throw new RuntimeException('wallet_transactions is an immutable ledger: UPDATE is forbidden.');
        });

        static::deleting(function (): void {
            throw new RuntimeException('wallet_transactions is an immutable ledger: DELETE is forbidden.');
        });
    }

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class, 'user_id');
    }

    protected static function newFactory(): WalletTransactionFactory
    {
        return WalletTransactionFactory::new();
    }
}
