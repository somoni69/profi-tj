<?php

declare(strict_types=1);

namespace App\Modules\Billing\Models;

use App\Modules\Auth\Models\User;
use App\Support\Concerns\HasVersion7Uuids;
use Database\Factories\WalletFactory;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;

/**
 * Кошелек мастера. PK = user_id. Баланс меняется ТОЛЬКО ledger-сервисом
 * внутри DB::transaction + lockForUpdate (см. WalletServiceInterface).
 */
class Wallet extends Model
{
    /** @use HasFactory<WalletFactory> */
    use HasFactory;

    use HasVersion7Uuids;

    protected $primaryKey = 'user_id';

    public $incrementing = false;

    protected $keyType = 'string';

    // Балансы НЕ fillable (аудит L1): массовое присваивание не должно
    // менять деньги — только ledger-сервис прямым присваиванием под блокировкой.
    protected $fillable = [
        'user_id',
    ];

    protected function casts(): array
    {
        return [
            'balance_tjs' => 'decimal:2',
            'bonus_balance_tjs' => 'decimal:2',
        ];
    }

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class, 'user_id');
    }

    public function transactions(): HasMany
    {
        return $this->hasMany(WalletTransaction::class, 'user_id', 'user_id');
    }

    protected static function newFactory(): WalletFactory
    {
        return WalletFactory::new();
    }
}
