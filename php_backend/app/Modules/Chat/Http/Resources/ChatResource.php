<?php

declare(strict_types=1);

namespace App\Modules\Chat\Http\Resources;

use App\Modules\Chat\Models\Chat;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * @mixin Chat
 */
class ChatResource extends JsonResource
{
    /**
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        $viewerId = $request->user()?->id;
        $isClient = $this->client_id === $viewerId;

        // Relations всегда eager-loaded в ChatService::listForUser.
        $interlocutor = $isClient ? $this->specialist : $this->client;
        $interlocutorId = $isClient ? $this->specialist_id : $this->client_id;

        return [
            'id' => $this->id,
            // null — чат из анкеты мастера, без заказа.
            'order' => $this->order_id === null ? null : [
                'id' => $this->order_id,
                'title' => $this->whenLoaded('order', fn () => $this->order?->title),
            ],
            'interlocutor' => [
                'id' => $interlocutorId,
                // Имя берётся динамически из User: удалённый аккаунт → заглушка.
                'name' => ($interlocutor->name ?? null) ?: 'Удалённый аккаунт',
                'avatar_url' => $interlocutor->avatar_url ?? null,
            ],
            'last_message' => $this->whenLoaded('lastMessage', fn () => $this->lastMessage === null ? null : [
                // Фото без подписи: body — «Фото» фолбэк для клиентов без
                // локализации превью (API на ru). has_attachment позволяет
                // клиенту показать локализованное слово вместо фолбэка.
                'body' => $this->lastMessage->body !== ''
                    ? $this->lastMessage->body
                    : ($this->lastMessage->attachment_s3_key !== null ? 'Фото' : ''),
                'has_attachment' => $this->lastMessage->attachment_s3_key !== null,
                'created_at' => $this->lastMessage->created_at?->toIso8601String(),
                'sender_id' => $this->lastMessage->sender_id,
            ]),
            'unread_count' => (int) ($this->unread_count ?? 0),
        ];
    }
}
