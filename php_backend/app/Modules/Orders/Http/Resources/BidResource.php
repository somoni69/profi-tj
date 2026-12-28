<?php

declare(strict_types=1);

namespace App\Modules\Orders\Http\Resources;

use App\Enums\BidStatus;
use App\Modules\Specialist\Http\Resources\SpecialistCardResource;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;
use Illuminate\Http\Resources\Json\JsonResource;
use Illuminate\Pagination\AbstractPaginator;

/**
 * Отклик мастера: {id, specialist: SpecialistCardResource, proposed_price_tjs,
 * message, status, created_at}. В /bids/my дополнительно order — карточка
 * заказа со статусом.
 * specialist_phone — только клиенту-владельцу (forClient) после обмена контактами.
 */
class BidResource extends JsonResource
{
    public function __construct(
        $resource,
        private readonly bool $forClient = false,
    ) {
        parent::__construct($resource);
    }

    /**
     * Коллекция откликов для клиента-владельца заказа: телефон мастера
     * виден после обмена контактами. Пагинация сохраняется.
     */
    public static function forClientCollection(AbstractPaginator $paginator): AnonymousResourceCollection
    {
        $paginator->setCollection(
            $paginator->getCollection()->map(fn ($bid) => new static($bid, forClient: true))
        );

        return new AnonymousResourceCollection($paginator, static::class);
    }

    /**
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        $profile = $this->specialist?->specialistProfile;

        if ($profile !== null && ! $profile->relationLoaded('user')) {
            $profile->setRelation('user', $this->specialist);
        }

        $data = [
            'id' => $this->id,
            'specialist' => $profile !== null ? new SpecialistCardResource($profile) : null,
            'proposed_price_tjs' => $this->proposed_price_tjs,
            'paid_amount_tjs' => $this->paid_amount_tjs,
            'message' => $this->message,
            'status' => $this->status->value,
            'created_at' => $this->created_at?->toIso8601String(),
        ];

        if ($this->forClient && in_array($this->status, [BidStatus::ContactsExchanged, BidStatus::Accepted], true)) {
            $data['specialist_phone'] = $this->specialist?->phone;
        }

        if ($this->resource->relationLoaded('order')) {
            $order = $this->resource->order;

            $data['order'] = $order !== null ? [
                ...(new OrderCardResource($order))->resolve($request),
                'status' => $order->status->value,
            ] : null;
        }

        return $data;
    }
}
