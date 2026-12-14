<?php

declare(strict_types=1);

namespace App\Modules\Chat\Http\Resources;

use App\Modules\Chat\Models\ChatMessage;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;
use Illuminate\Support\Facades\Storage;

/**
 * @mixin ChatMessage
 */
class ChatMessageResource extends JsonResource
{
    /**
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'sender_id' => $this->sender_id,
            'body' => $this->body,
            // Вложение — публичное фото на диске public_media (как портфолио
            // и фото заказа); ключ отдаём только вместе с наличием файла,
            // сам ключ (s3_key) в API не утекает.
            'attachment_url' => $this->when(
                $this->attachment_s3_key !== null,
                fn () => Storage::disk('public_media')->url($this->attachment_s3_key),
            ),
            'read_at' => $this->read_at?->toIso8601String(),
            'created_at' => $this->created_at?->toIso8601String(),
        ];
    }
}
