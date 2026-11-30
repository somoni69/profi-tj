<?php

declare(strict_types=1);

namespace App\Modules\Orders\Http\Controllers;

use App\Enums\BidStatus;
use App\Enums\OrderStatus;
use App\Modules\Catalog\Models\Category;
use App\Modules\Orders\Http\Requests\StoreOrderRequest;
use App\Modules\Orders\Http\Resources\OrderCardResource;
use App\Modules\Orders\Http\Resources\OrderResource;
use App\Modules\Orders\Models\Order;
use App\Modules\Orders\Models\OrderBid;
use App\Modules\Orders\Services\OrderService;
use App\Modules\Specialist\Http\Resources\SpecialistCardResource;
use App\Modules\Specialist\Models\SpecialistService;
use App\Modules\Specialist\Services\GeoMatching;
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
    ) {}

    public function store(StoreOrderRequest $request): JsonResponse
    {
        $order = $this->orders->create(
            $request->user(),
            $request->validated(),
            $request->file('photos', []),
        );

        $order->load(['category', 'city', 'district', 'client', 'attachments']);

        return (new OrderResource($order, ownerView: true))->response()->setStatusCode(201);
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
            ->whereIn('category_id', $this->matchingCategoryIds($user->id))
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

            return (new OrderResource($order, ownerView: true))->response();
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
            && in_array($order->category_id, $this->matchingCategoryIds($user->id), true);

        abort_unless($bid !== null || $inFeed, 404, 'Заказ не найден.');

        $exchanged = $bid !== null
            && in_array($bid->status, [BidStatus::ContactsExchanged, BidStatus::Accepted], true);

        return (new OrderResource($order, ownerView: false, contactsExchanged: $exchanged))->response();
    }

    /**
     * Категории заказов, подходящих мастеру: его услуги + родительские
     * категории услуг (заказ в корне) + подкатегории услуг (мастер в корне).
     *
     * @return array<int, string>
     */
    private function matchingCategoryIds(string $userId): array
    {
        $serviceIds = SpecialistService::query()
            ->where('user_id', $userId)
            ->pluck('category_id');

        if ($serviceIds->isEmpty()) {
            return [];
        }

        $parents = Category::query()
            ->whereIn('id', $serviceIds)
            ->pluck('parent_id')
            ->filter();

        $children = Category::query()
            ->whereIn('parent_id', $serviceIds)
            ->pluck('id');

        return $serviceIds->merge($parents)->merge($children)->unique()->values()->all();
    }
}
