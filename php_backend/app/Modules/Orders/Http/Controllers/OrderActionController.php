<?php

declare(strict_types=1);

namespace App\Modules\Orders\Http\Controllers;

use App\Modules\Orders\Http\Requests\ChooseBidRequest;
use App\Modules\Orders\Http\Requests\CompleteOrderRequest;
use App\Modules\Orders\Http\Resources\BidResource;
use App\Modules\Orders\Http\Resources\OrderResource;
use App\Modules\Orders\Models\Order;
use App\Modules\Orders\Models\OrderBid;
use App\Modules\Orders\Services\IdempotencyStore;
use App\Modules\Orders\Services\OrderService;
use App\Modules\Reviews\Contracts\ReviewFeed;
use App\Modules\Reviews\Contracts\ReviewWriter;
use App\Modules\Specialist\Http\Resources\SpecialistCardResource;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

/**
 * Статусные действия клиента над заказом: choose / open-contact / complete / cancel.
 */
class OrderActionController
{
    public function __construct(
        private readonly OrderService $orders,
        private readonly IdempotencyStore $idempotency,
        private readonly ReviewFeed $reviews,
        private readonly ReviewWriter $reviewWriter,
    ) {}

    public function choose(ChooseBidRequest $request, Order $order): JsonResponse
    {
        $bid = $this->orders->choose($request->user(), $order, $request->validated('bid_id'));

        $this->prepareBid($bid);

        return (new BidResource($bid, forClient: true))->response();
    }

    public function openContact(ChooseBidRequest $request, Order $order): JsonResponse
    {
        $validated = $request->validated();
        $bidId = (string) $validated['bid_id'];
        $key = $validated['idempotency_key'] ?? null;
        $key = is_string($key) && $key !== '' ? $key : null;

        if ($key === null) {
            $bid = $this->orders->openContact($request->user(), $order, $bidId);
            $this->prepareBid($bid);

            return (new BidResource($bid, forClient: true))->response()
                ->header('Idempotent-Replay', 'false');
        }

        $changed = false;

        $outcome = $this->idempotency->once(
            $request->user(),
            $key,
            IdempotencyStore::OP_OPEN_CONTACT,
            [
                'order_id' => $order->id,
                'bid_id' => $bidId,
            ],
            function () use ($request, $order, $bidId, &$changed): array {
                $exchange = $this->orders->exchangeContacts($request->user(), $order, $bidId);
                $changed = $exchange['changed'];
                $this->prepareBid($exchange['bid']);

                return [
                    'status' => 200,
                    'body' => ['data' => (new BidResource($exchange['bid'], forClient: true))->resolve($request)],
                ];
            },
        );

        if (! $outcome->replay && $changed) {
            $bid = OrderBid::query()->findOrFail($outcome->body['data']['id']);
            $this->orders->notifyContactOpened($bid, $order);
        }

        return response()->json($outcome->body, $outcome->status)
            ->header('Idempotent-Replay', $outcome->replay ? 'true' : 'false');
    }

    /**
     * Завершение вместе с отзывом: либо сохраняется и то и другое, либо ничего.
     */
    public function complete(CompleteOrderRequest $request, Order $order): JsonResponse
    {
        $order = DB::transaction(function () use ($request, $order): Order {
            $completed = $this->orders->complete($request->user(), $order);
            $this->reviewWriter->createForOrder(
                $completed->id,
                $request->user(),
                (int) $request->validated('rating'),
                $request->validated('comment'),
            );

            return $completed;
        }, 3);
        $order->load(['category', 'city', 'district', 'client', 'attachments']);

        return (new OrderResource(
            $order,
            ownerView: true,
            hasReview: $this->reviews->existsForOrder($order->id),
        ))->response();
    }

    public function cancel(Request $request, Order $order): JsonResponse
    {
        $order = $this->orders->cancel($request->user(), $order);
        $order->load(['category', 'city', 'district', 'client', 'attachments']);

        return (new OrderResource($order, ownerView: true))->response();
    }

    /** Карточка мастера как в POST /bids: город и услуги одним запросом. */
    private function prepareBid(OrderBid $bid): void
    {
        $bid->load('specialist.specialistProfile.user.city');

        if ($bid->specialist?->specialistProfile !== null) {
            SpecialistCardResource::attachServices(collect([$bid->specialist->specialistProfile]));
        }
    }
}
