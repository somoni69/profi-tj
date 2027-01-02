<?php

declare(strict_types=1);

namespace App\Modules\Chat\Models;

use App\Modules\Auth\Models\User;
use App\Modules\Orders\Models\Order;
use App\Support\Concerns\HasVersion7Uuids;
use Database\Factories\ChatFactory;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Database\Eloquent\Relations\HasOne;

/**
 * Чат клиент ↔ мастер (по заказу или прямой при order_id = null).
 * UNIQUE(order_id, specialist_id); для прямых чатов — chats_direct_unique.
 */
class Chat extends Model
{
    /** @use HasFactory<ChatFactory> */
    use HasFactory;

    use HasVersion7Uuids;

    protected $fillable = [
        'order_id',
        'client_id',
        'specialist_id',
        'last_message_at',
    ];

    protected function casts(): array
    {
        return [
            'last_message_at' => 'datetime',
        ];
    }

    public function order(): BelongsTo
    {
        return $this->belongsTo(Order::class);
    }

    public function client(): BelongsTo
    {
        return $this->belongsTo(User::class, 'client_id');
    }

    public function specialist(): BelongsTo
    {
        return $this->belongsTo(User::class, 'specialist_id');
    }

    public function messages(): HasMany
    {
        return $this->hasMany(ChatMessage::class);
    }

    /**
     * Последнее сообщение чата.
     *
     * latestOfMany() здесь нельзя: он берёт max(id), а max(uuid) в PostgreSQL
     * нет. limit(1) при eager load Laravel превращает в row_number() с
     * разбиением по chat_id: один проход по сообщениям страницы чатов вместо
     * коррелированного подзапроса на каждую строку переписки.
     */
    public function lastMessage(): HasOne
    {
        return $this->hasOne(ChatMessage::class)
            ->orderByDesc('created_at')
            ->orderByDesc('id')
            ->limit(1);
    }

    protected static function newFactory(): ChatFactory
    {
        return ChatFactory::new();
    }
}
