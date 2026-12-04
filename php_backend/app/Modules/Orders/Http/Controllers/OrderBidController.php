<?php

declare(strict_types=1);

namespace App\Modules\Orders\Http\Controllers;

use App\Enums\BidStatus;
use App\Modules\Orders\Http\Requests\StoreBidRequest;
use App\Modules\Orders\Http\Resources\BidResource;
use App\Modules\Orders\Models\Order;
use App\Modules\Orders\Models\OrderBid;
use App\Modules\Orders\Services\IdempotencyStore;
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
    public function __construct(
        private readonly OrderService $orders,
        private readonly IdempotencyStore $idempotency,
    ) {}

    public function store(StoreBidRequest $request, Order $order): JsonResponse
    {
        $validated = $request->validated();
        $attributes = [
            'message' => $validated['message'],
            'proposed_price_tjs' => $validated['proposed_price_tjs'] ?? null,
        ];
        $key = $this->idempotencyKey($validated);

        if ($key === null) {
            $bid = $this->orders->placeBid($request->user(), $order, $attributes);

            return $this->bidJson($bid, 201, false);
        }

        $price = $attributes['proposed_price_tjs'];

        $outcome = $this->idempotency->once(
            $request->user(),
            $key,
            IdempotencyStore::OP_BID,
            [
                'order_id' => $order->id,
                'message' => (string) $attributes['message'],
                'proposed_price_tjs' => $price === null || $price === ''
                    ? null
                    : number_format((float) $price, 2, '.', ''),
            ],
            function () use ($request, $order, $attributes): array {
                $bid = $this->orders->createBid($request->user(), $order, $attributes);
                $this->prepareBid($bid);

                return [
                    'status' => 201,
                    'body' => ['data' => (new BidResource($bid))->resolve($request)],
                ];
            },
        );

        $bid = OrderBid::query()->findOrFail($outcome->body['data']['id']);
        $this->orders->openBidChat($bid);

        if (! $outcome->replay) {
            $this->orders->notifyClientOfBid($bid, $request->user(), $order);
        }

        return response()->json($outcome->body, $outcome->status)
            ->header('Idempotent-Replay', $outcome->replay ? 'true' : 'false');
    }

    private function bidJson(OrderBid $bid, int $status, bool $replay): JsonResponse
    {
        $this->prepareBid($bid);

        return (new BidResource($bid))->response()
            ->setStatusCode($status)
            ->header('Idempotent-Replay', $replay ? 'true' : 'false');
    }

    private function prepareBid(OrderBid $bid): void
    {
        $bid->load('specialist.specialistProfile.user.city');

        if ($bid->specialist?->specialistProfile !== null) {
            SpecialistCardResource::attachServices(collect([$bid->specialist->specialistProfile]));
        }
    }

    /**
     * @param  array<string, mixed>  $validated
     */
    private function idempotencyKey(array $validated): ?string
    {
        $key = $validated['idempotency_key'] ?? null;

        return is_string($key) && $key !== '' ? $key : null;
    }

    /**
     * GET /orders/{order}/bids — список откликов владельцу (пагинация).
     * GET ничего не меняет: отметка «клиент просмотрел» — отдельный
     * POST /orders/{order}/bids/viewed.
     */
    public function index(Request $request, Order $order): AnonymousResourceCollection
    {
        // Чужой заказ — как будто не существует: 404, а не 403 (B-L1).
        abort_unless($order->client_id === $request->user()->id, 404, 'Заказ не найден.');

        $bids = $order->bids()
            ->with('specialist.specialistProfile.user.city')
            ->latest()
            ->paginate(20)
            ->withQueryString();

        SpecialistCardResource::attachServices(
            $bids->getCollection()
                ->map(fn (OrderBid $bid) => $bid->specialist?->specialistProfile)
                ->filter()
                ->values()
        );

        return BidResource::forClientCollection($bids);
    }

    /**
     * POST /orders/{order}/bids/viewed — владелец отмечает отклики
     * просмотренными (sent → viewed_by_client). Идемпотентно.
     */
    public function markViewed(Request $request, Order $order): JsonResponse
    {
        // Чужой заказ — как будто не существует: 404, а не 403 (B-L1).
        abort_unless($order->client_id === $request->user()->id, 404, 'Заказ не найден.');

        $viewed = $order->bids()
            ->where('status', BidStatus::Sent)
            ->update(['status' => BidStatus::ViewedByClient]);

        return response()->json(['data' => ['viewed' => $viewed]]);
    }

    public function my(Request $request): AnonymousResourceCollection
    {
        $bids = OrderBid::query()
            ->where('specialist_id', $request->user()->id)
            ->with([
                'order.category', 'order.city', 'order.district', 'order.client',
                'specialist.specialistProfile.user.city',
            ])
            ->latest()
            ->paginate(20)
            ->withQueryString();

        SpecialistCardResource::attachServices(
            $bids->getCollection()
                ->map(fn (OrderBid $bid) => $bid->specialist?->specialistProfile)
                ->filter()
                ->values()
        );

        return BidResource::collection($bids);
    }
}
