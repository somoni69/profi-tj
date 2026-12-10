<?php

declare(strict_types=1);

namespace App\Modules\Catalog\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * Категория каталога (дерево). Поля строго по docs/api-contract.md §Catalog.
 */
class CategoryResource extends JsonResource
{
    /**
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'parent_id' => $this->parent_id,
            'slug' => $this->slug,
            'name_ru' => $this->name_ru,
            'name_tg' => $this->name_tg,
            'icon_svg' => $this->icon_svg,
            'lead_price_tjs' => $this->lead_price_tjs,
            'contact_open_price_tjs' => $this->contact_open_price_tjs,
            'sort_order' => $this->sort_order,
            'children' => self::collection($this->whenLoaded('children')),
        ];
    }
}
