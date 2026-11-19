<?php

declare(strict_types=1);

namespace App\Modules\Orders\Http\Controllers;

use App\Enums\BidStatus;
use App\Modules\Orders\Http\Requests\StoreBidRequest;
use App\Modules\Orders\Http\Resources\BidResource;
use App\Modules\Orders\Models\Order;
use App\Modules\Orders\Models\OrderBid;
use App\Modules\Orders\Services\OrderService;
use App\Modules\Specialist\Http\Resources\SpecialistCardResource;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;

/**
 * Отклики мастеров: создание (платное), список владельцу, мои отклики.
 */
class OrderBidController
{
    public function __construct(private readonly OrderService $orders) {}

    public function store(StoreBidRequest $request, Order $order): JsonResponse
    {
        $bid = $this->orders->placeBid($request->user(), $order, $request->validated());

        $bid->load('specialist.specialistProfile.user.city');
        if ($bid->specialist?->specialistProfile !== null) {
            SpecialistCardResource::attachServices(collect([$bid->specialist->specialistProfile]));
        }

        return (new BidResource($bid))->response()->setStatusCode(201);
    }

    public function index(Request $request, Order $order): AnonymousResourceCollection
    {
        abort_unless($order->client_id === $request->user()->id, 403, 'Отклики видит только владелец заказа.');

        $bids = $order->bids()
            ->with('specialist.specialistProfile.user.city')
            ->latest()
            ->get();

        SpecialistCardResource::attachServices(
            $bids->map(fn (OrderBid $bid) => $bid->specialist?->specialistProfile)->filter()
        );

        // Клиент просмотрел отклики: sent → viewed_by_client.
        $order->bids()
            ->where('status', BidStatus::Sent)
            ->update(['status' => BidStatus::ViewedByClient]);

        return new AnonymousResourceCollection(
            $bids->map(fn (OrderBid $bid) => new BidResource($bid, forClient: true)),
            BidResource::class,
        );
    }

    public function my(Request $request): AnonymousResourceCollection
    {
        $bids = OrderBid::query()
            ->where('specialist_id', $request->user()->id)
            ->with(['order.category', 'order.city', 'order.district', 'order.client'])
            ->latest()
            ->paginate(20)
            ->withQueryString();

        return BidResource::collection($bids);
    }
}