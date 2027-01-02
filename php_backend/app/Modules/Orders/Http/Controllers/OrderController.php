<?php

declare(strict_types=1);

namespace App\Modules\Orders\Http\Controllers;

use App\Enums\BidStatus;
use App\Enums\OrderStatus;
use App\Enums\UserStatus;
use App\Modules\Orders\Http\Requests\StoreOrderRequest;
use App\Modules\Orders\Http\Resources\OrderCardResource;
use App\Modules\Orders\Http\Resources\OrderResource;
use App\Modules\Orders\Models\Order;
use App\Modules\Orders\Models\OrderBid;
use App\Modules\Orders\Services\IdempotencyStore;
use App\Modules\Orders\Services\OrderService;
use App\Modules\Reviews\Contracts\ReviewFeed;
use App\Modules\Specialist\Http\Resources\SpecialistCardResource;
use App\Support\Geo\GeoMatching;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;

/**
 * Заказы клиента: создание, мои заказы, лента мастера, просмотр.
 */
class OrderController
{
    public function __construct(
        private readonly OrderService $orders,
        private readonly GeoMatching $geo,
        private readonly IdempotencyStore $idempotency,
        private readonly ReviewFeed $reviews,
    ) {}

    /**
     * POST /orders.
     *
     * С заголовком Idempotency-Key создание идемпотентно: повтор с тем же
     * ключом и тем же телом возвращает тот же заказ (201, заголовок
     * Idempotent-Replay: true), а с другим телом — 422 по ключу. Без
     * заголовка поведение прежнее: обычное создание, Idempotent-Replay: false.
     *
     * При повторе мутация не выполняется: заказ, фото и событие
     * OrderPublished (матчинг мастеров и push) — один раз.
     */
    public function store(StoreOrderRequest $request): JsonResponse
    {
        $validated = $request->validated();
        $attributes = $this->orderAttributes($validated);
        $photos = $request->file('photos', []);
        $key = $this->idempotencyKey($validated);

        if ($key === null) {
            $order = $this->orders->create($request->user(), $attributes, $photos);
            $order->load(['category', 'city', 'district', 'client', 'attachments']);

            return (new OrderResource($order, ownerView: true))
                ->response()
                ->setStatusCode(201)
                ->header('Idempotent-Replay', 'false');
        }

        /** @var list<string> $storedKeys */
        $storedKeys = [];

        try {
            $outcome = $this->idempotency->once(
                $request->user(),
                $key,
                IdempotencyStore::OP_ORDER_CREATE,
                IdempotencyStore::orderCreatePayload($attributes),
                function () use ($request, $attributes, $photos, &$storedKeys): array {
                    $order = $this->orders->create($request->user(), $attributes, $photos);
                    $order->load(['category', 'city', 'district', 'client', 'attachments']);
                    $storedKeys = [...$storedKeys, ...$order->attachments->pluck('s3_key')->all()];

                    return [
                        'status' => 201,
                        'body' => ['data' => (new OrderResource($order, ownerView: true))->resolve($request)],
                    ];
                },
            );
        } finally {
            // Параллельный повтор с тем же ключом мог выиграть: наш заказ
            // откатился вместе с once(), а его файлы остались в бакете.
            $this->orders->discardOrphanPhotos($storedKeys);
        }

        return response()->json($outcome->body, $outcome->status)
            ->header('Idempotent-Replay', $outcome->replay ? 'true' : 'false');
    }

    /**
     * Поля заказа из валидированного запроса: без фото и без ключа
     * идемпотентности — в заказ они не попадают.
     *
     * @param  array<string, mixed>  $validated
     * @return array<string, mixed>
     */
    private function orderAttributes(array $validated): array
    {
        return [
            'category_id' => $validated['category_id'],
            'city_id' => $validated['city_id'],
            'district_id' => $validated['district_id'] ?? null,
            'title' => $validated['title'],
            'description' => $validated['description'],
            'budget_tjs' => $validated['budget_tjs'] ?? null,
            'address_text' => $validated['address_text'] ?? null,
            'latitude' => $validated['latitude'] ?? null,
            'longitude' => $validated['longitude'] ?? null,
            'desired_date' => $validated['desired_date'] ?? null,
            'urgency' => $validated['urgency'],
        ];
    }

    /**
     * @param  array<string, mixed>  $validated
     */
    private function idempotencyKey(array $validated): ?string
    {
        $key = $validated['idempotency_key'] ?? null;

        return is_string($key) && $key !== '' ? $key : null;
    }

    public function my(Request $request): AnonymousResourceCollection
    {
        $orders = Order::query()
            ->where('client_id', $request->user()->id)
            ->with(['category', 'city', 'district', 'client', 'attachments'])
            ->latest()
            ->paginate(20)
            ->withQueryString();

        return OrderResource::collection($orders);
    }

    public function feed(Request $request): AnonymousResourceCollection
    {
        $user = $request->user();
        abort_unless($user->is_specialist_activated, 403, 'Лента доступна только активированному мастеру.');

        $filters = $request->validate([
            'category_id' => ['nullable', 'uuid'],
            'city_id' => ['nullable', 'uuid'],
            'district_id' => ['nullable', 'uuid'],
            'lat' => ['nullable', 'numeric', 'between:-90,90', 'required_with:lng'],
            'lng' => ['nullable', 'numeric', 'between:-180,180', 'required_with:lat'],
            'radius_km' => ['nullable', 'numeric', 'min:1', 'max:200'],
        ]);

        $query = Order::query()
            ->where('status', OrderStatus::Published)
            ->where('client_id', '!=', $user->id)
            // Заблокированные и удалённые клиенты в ленту не попадают.
            ->whereHas('client', fn ($client) => $client->where('status', UserStatus::Active))
            ->whereIn('category_id', $this->orders->matchingCategoryIds($user->id))
            ->with(['category', 'city', 'district', 'client']);

        if (! empty($filters['category_id'])) {
            $query->where('category_id', $filters['category_id']);
        }
        if (! empty($filters['city_id'])) {
            $query->where('city_id', $filters['city_id']);
        }
        if (! empty($filters['district_id'])) {
            $query->where('district_id', $filters['district_id']);
        }

        if (isset($filters['lat'], $filters['lng'])) {
            $this->geo->scopeWithinRadius(
                $query,
                (float) $filters['lat'],
                (float) $filters['lng'],
                (float) ($filters['radius_km'] ?? config('profi.geo.default_radius_km')),
                'location_latitude',
                'location_longitude',
                'location',
            );
        }

        $paginator = $query->latest()->paginate(20)->withQueryString();

        // Статус своего отклика — одним запросом на страницу (пропускаем для пустой).
        $orderIds = $paginator->getCollection()->pluck('id');
        $myStatuses = $orderIds->isEmpty()
            ? collect()
            : OrderBid::query()
                ->where('specialist_id', $user->id)
                ->whereIn('order_id', $orderIds)
                ->toBase()
                ->pluck('status', 'order_id');

        $paginator->getCollection()->each(
            fn (Order $order) => $order->setAttribute('my_bid_status', $myStatuses->get($order->id))
        );

        return OrderCardResource::collection($paginator);
    }

    public function show(Request $request, Order $order): JsonResponse
    {
        $user = $request->user();
        $order->load(['category', 'city', 'district', 'client', 'attachments']);

        if ($order->client_id === $user->id) {
            // Владелец: видит отклики, вложения,location и телефон.
            $order->load('bids.specialist.specialistProfile.user.city');
            SpecialistCardResource::attachServices(
                $order->bids->map(fn (OrderBid $bid) => $bid->specialist?->specialistProfile)->filter()
            );

            return (new OrderResource(
                $order,
                ownerView: true,
                hasReview: $this->reviews->existsForOrder($order->id),
            ))->response();
        }

        abort_unless($user->is_specialist_activated, 403, 'Нет доступа к этому заказу.');

        // Специалист: заказ без контактов клиента, пока его отклик не обменян.
        $bid = OrderBid::query()
            ->where('order_id', $order->id)
            ->where('specialist_id', $user->id)
            ->first();

        // Чужой UUID не открывает адрес: только свой отклик или живой заказ
        // из ленты (опубликован и подходит по услугам мастера).
        $inFeed = $bid === null
            && $order->status === OrderStatus::Published
            && $order->client?->status === UserStatus::Active
            && in_array($order->category_id, $this->orders->matchingCategoryIds($user->id), true);

        abort_unless($bid !== null || $inFeed, 404, 'Заказ не найден.');

        $exchanged = $bid !== null
            && in_array($bid->status, [BidStatus::ContactsExchanged, BidStatus::Accepted], true);

        $order->setAttribute('my_bid_status', $bid?->status->value);

        return (new OrderResource($order, ownerView: false, contactsExchanged: $exchanged))->response();
    }
}
