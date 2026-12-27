<?php

declare(strict_types=1);

namespace App\Modules\Orders\Http\Resources;

use App\Modules\Orders\Models\OrderAttachment;
use App\Modules\Orders\Models\OrderBid;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;
use Illuminate\Support\Facades\Storage;

/**
 * Полный заказ. Владелец-client: bids + attachments + client_id + location + телефон.
 * Специалист: без контактов клиента (client_id, attachments, location, телефон),
 * пока его отклик не contacts_exchanged/accepted.
 */
class OrderResource extends JsonResource
{
    public function __construct(
        $resource,
        private readonly bool $ownerView = false,
        private readonly bool $contactsExchanged = false,
        private readonly ?bool $hasReview = null,
    ) {
        parent::__construct($resource);
    }

    /**
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        $data = (new OrderCardResource($this->resource))->resolve($request);

        $data['status'] = $this->status->value;
        $data['chosen_specialist_id'] = $this->chosen_specialist_id;

        // Точные координаты, телефон, client_id и фото проблемы — владельцу
        // заказа и мастеру после обмена контактами. До обмена мастер видит
        // адрес текстом (как в ленте), но не точку на карте, не UUID клиента
        // (иначе клиент связывает свои заказы между мастерами) и не фото
        // (фото видны только после оплаты открытия контакта).
        $viewerId = $request->user()?->id;
        $isOwner = $viewerId !== null && $viewerId === $this->client_id;

        if ($isOwner || $this->ownerView || $this->contactsExchanged) {
            // client_id — UUID владельца (не персональные данные): нужен клиенту,
            // чтобы распознать свой заказ и увидеть отклики/кнопки управления.
            $data['client_id'] = $this->client_id;

            $data['attachments'] = collect(
                $this->resource->relationLoaded('attachments') ? $this->resource->attachments : []
            )->map(fn (OrderAttachment $attachment): array => [
                'id' => $attachment->id,
                'url' => Storage::disk('public_media')->url($attachment->s3_key),
            ])->values()->all();

            $data['location'] = ($this->location_latitude !== null && $this->location_longitude !== null)
                ? [
                    'latitude' => (float) $this->location_latitude,
                    'longitude' => (float) $this->location_longitude,
                ]
                : null;
            $data['client']['phone'] = $this->client?->phone;
        }

        // Оставлен ли отзыв — только владельцу (контроллер передаёт значение).
        if ($isOwner && $this->hasReview !== null) {
            $data['has_review'] = $this->hasReview;
        }

        // Отклики видит только владелец (relation загружает контроллер).
        if ($this->resource->relationLoaded('bids')) {
            $data['bids'] = $this->resource->bids
                ->map(fn (OrderBid $bid) => (new BidResource($bid, forClient: true))->resolve($request))
                ->values()->all();
        }

        return $data;
    }
}
