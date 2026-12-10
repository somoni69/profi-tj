<?php

declare(strict_types=1);

namespace App\Modules\Specialist\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * Услуга мастера (прайс-лист): полный вид для управления и публичного профиля.
 */
class SpecialistServiceResource extends JsonResource
{
    /**
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'category_id' => $this->category_id,
            'category_slug' => $this->category?->slug,
            'price_from_tjs' => $this->price_from_tjs,
            'price_unit' => $this->price_unit->value,
            'comment' => $this->comment,
        ];
    }
}
