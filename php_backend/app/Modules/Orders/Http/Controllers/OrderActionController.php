<?php

declare(strict_types=1);

namespace App\Modules\Orders\Http\Controllers;

use App\Modules\Orders\Http\Requests\ChooseBidRequest;
use App\Modules\Orders\Http\Resources\BidResource;
use App\Modules\Orders\Http\Resources\OrderResource;
use App\Modules\Orders\Models\Order;
use App\Modules\Orders\Services\OrderService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

/**
 * Статусные действия клиента над заказом: choose / open-contact / complete / cancel.
 */
class OrderActionController
{
    public function __construct(private readonly OrderService $orders) {}

    public function choose(ChooseBidRequest $request, Order $order): JsonResponse
    {
        $bid = $this->orders->choose($request->user(), $order, $request->validated('bid_id'));

        $bid->load('specialist.specialistProfile.user.city');

        return (new BidResource($bid, forClient: true))->response();
    }

    public function openContact(ChooseBidRequest $request, Order $order): JsonResponse
    {
        $bid = $this->orders->openContact($request->user(), $order, $request->validated('bid_id'));

        $bid->load('specialist.specialistProfile.user.city');

        return (new BidResource($bid, forClient: true))->response();
    }

    public function complete(Request $request, Order $order): JsonResponse
    {
        $order = $this->orders->complete($request->user(), $order);
        $order->load(['category', 'city', 'district', 'client', 'attachments']);

        return (new OrderResource($order, ownerView: true))->response();
    }

    public function cancel(Request $request, Order $order): JsonResponse
    {
        $order = $this->orders->cancel($request->user(), $order);
        $order->load(['category', 'city', 'district', 'client', 'attachments']);

        return (new OrderResource($order, ownerView: true))->response();
    }
}