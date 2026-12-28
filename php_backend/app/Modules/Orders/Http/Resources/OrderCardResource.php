<?php

declare(strict_types=1);

namespace App\Modules\Orders\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * Карточка заказа в ленте мастера (docs/api-contract.md §Orders).
 * Телефон клиента СКРЫТ: client только {name}.
 * my_bid_status — статус отклика самого мастера; есть только там, где его
 * проставил контроллер (лента и просмотр заказа мастером).
 */
class OrderCardResource extends JsonResource
{
    /**
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        $data = [
            'id' => $this->id,
            'title' => $this->title,
            'description' => $this->description,
            'budget_tjs' => $this->budget_tjs,
            'category' => $this->category !== null ? [
                'id' => $this->category->id,
                'name_ru' => $this->category->name_ru,
                'name_tg' => $this->category->name_tg,
            ] : null,
            'city' => $this->city !== null ? [
                'id' => $this->city->id,
                'slug' => $this->city->slug,
                'name_ru' => $this->city->name_ru,
                'name_tg' => $this->city->name_tg,
            ] : null,
            'district' => $this->district !== null ? [
                'id' => $this->district->id,
                'name_ru' => $this->district->name_ru,
                'name_tg' => $this->district->name_tg,
            ] : null,
            'address_text' => $this->address_text,
            'desired_date' => $this->desired_date?->toIso8601String(),
            'urgency' => $this->urgency->value,
            'bids_count' => $this->bids_count,
            'created_at' => $this->created_at?->toIso8601String(),
            'client' => [
                'name' => $this->client?->name ?? 'Удалённый аккаунт',
            ],
        ];

        if (array_key_exists('my_bid_status', $this->resource->getAttributes())) {
            $data['my_bid_status'] = $this->resource->getAttribute('my_bid_status');
        }

        return $data;
    }
}
