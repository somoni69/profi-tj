<?php

declare(strict_types=1);

namespace App\Modules\Reviews\Http\Controllers;

use App\Modules\Auth\Models\User;
use App\Modules\Orders\Models\Order;
use App\Modules\Reviews\Http\Requests\StoreReviewRequest;
use App\Modules\Reviews\Http\Resources\ReviewResource;
use App\Modules\Reviews\Models\Review;
use App\Modules\Reviews\Services\ReviewService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;

class ReviewController
{
    public function __construct(
        private readonly ReviewService $reviews,
    ) {}

    /**
     * POST /orders/{order}/reviews — отзыв клиента на завершённый заказ.
     */
    public function store(StoreReviewRequest $request, Order $order): JsonResponse
    {
        $review = $this->reviews->createForOrder(
            $order,
            $request->user(),
            (int) $request->validated('rating'),
            $request->validated('comment'),
        );

        return ReviewResource::make($review->load('client:id,name'))
            ->response()
            ->setStatusCode(201);
    }

    /**
     * GET /specialists/{userId}/reviews — публичная пагинация отзывов мастера.
     */
    public function index(Request $request, string $userId): AnonymousResourceCollection
    {
        abort_unless(
            User::query()->withTrashed()->whereKey($userId)->exists(),
            404,
            'Мастер не найден.',
        );

        return ReviewResource::collection(
            Review::query()
                ->where('specialist_id', $userId)
                ->with('client:id,name')
                ->orderByDesc('created_at')
                ->orderByDesc('id')
                ->paginate(15),
        );
    }
}
