<?php

declare(strict_types=1);

namespace App\Modules\Reviews\Models;

use App\Modules\Auth\Models\User;
use App\Modules\Orders\Models\Order;
use App\Support\Concerns\HasVersion7Uuids;
use Database\Factories\ReviewFactory;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

/**
 * Отзыв по завершённому заказу, один на заказ (order_id UNIQUE).
 */
class Review extends Model
{
    /** @use HasFactory<ReviewFactory> */
    use HasFactory;

    use HasVersion7Uuids;

    protected $fillable = [
        'order_id',
        'specialist_id',
        'client_id',
        'rating',
        'comment',
    ];

    protected function casts(): array
    {
        return [
            'rating' => 'integer',
            'hidden_at' => 'datetime',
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

    public function client(): BelongsTo
    {
        return $this->belongsTo(User::class, 'client_id');
    }

    protected static function newFactory(): ReviewFactory
    {
        return ReviewFactory::new();
    }
}
