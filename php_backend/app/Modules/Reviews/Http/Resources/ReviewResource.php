<?php

declare(strict_types=1);

namespace App\Modules\Reviews\Http\Resources;

use App\Modules\Reviews\Models\Review;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * @mixin Review
 */
class ReviewResource extends JsonResource
{
    /**
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'rating' => $this->rating,
            'comment' => $this->comment,
            // Имя клиента берётся динамически из User (with('client')).
            // Удалённый аккаунт (soft-delete / name=null) → заглушка.
            'client_name' => ($this->client?->name ?? null) ?: 'Удалённый аккаунт',
            'created_at' => $this->created_at?->toIso8601String(),
        ];
    }
}
