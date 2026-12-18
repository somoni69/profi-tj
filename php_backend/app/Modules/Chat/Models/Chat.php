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
 * Чат клиент ↔ мастер по заказу. UNIQUE(order_id, specialist_id).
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
     * Раньше здесь был latestOfMany('created_at'): Laravel строит подзапрос
     * с max(id) по PK, а в PostgreSQL 16 нет агрегата max(uuid) (его добавили
     * только в PG 20) — GET /chats падал с «function max(uuid) does not exist».
     *
     * Поэтому «одно из многих» собрано вручную: id последнего сообщения
     * ищем подзапросом с LIMIT 1 (индекс chat_messages(chat_id, created_at)
     * покрывает поиск). В отличие от hasOne()->orderByDesc() тянет ровно
     * одно сообщение на чат, а не всю переписку — как и было на latestOfMany.
     */
    public function lastMessage(): HasOne
    {
        return $this->hasOne(ChatMessage::class)
            ->whereRaw(
                'chat_messages.id = (select lm.id from chat_messages lm'
                .' where lm.chat_id = chat_messages.chat_id'
                .' order by lm.created_at desc, lm.id desc limit 1)'
            );
    }

    protected static function newFactory(): ChatFactory
    {
        return ChatFactory::new();
    }
}
