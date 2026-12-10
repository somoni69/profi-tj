<?php

declare(strict_types=1);

namespace App\Modules\Catalog\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class CityResource extends JsonResource
{
    /**
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'slug' => $this->slug,
            'name_ru' => $this->name_ru,
            'name_tg' => $this->name_tg,
            'center_lat' => $this->center_lat !== null ? (float) $this->center_lat : null,
            'center_lng' => $this->center_lng !== null ? (float) $this->center_lng : null,
            'districts' => DistrictResource::collection($this->whenLoaded('districts')),
        ];
    }
}
