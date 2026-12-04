<?php

declare(strict_types=1);

namespace App\Modules\Reviews\Http\Controllers;

use App\Modules\Auth\Models\User;
use App\Modules\Reviews\Http\Requests\StoreReviewRequest;
use App\Modules\Reviews\Http\Resources\ReviewResource;
use App\Modules\Reviews\Models\Review;
use App\Modules\Reviews\Services\ReviewService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;
use Illuminate\Support\Str;
use Illuminate\Validation\ValidationException;

class ReviewController
{
    public function __construct(
        private readonly ReviewService $reviews,
    ) {}

    /**
     * POST /orders/{order}/reviews — отзыв клиента на завершённый заказ.
     */
    public function store(StoreReviewRequest $request, string $order): JsonResponse
    {
        // Не-UUID в пути — 422 без обращения к БД: на PostgreSQL такой id
        // даёт SQLSTATE 22P02 (500) и мусор в логах.
        $this->assertUuid($order, 'order');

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
     * Размер страницы — 20 (docs/api-contract.md, раздел «Пагинация»).
     */
    public function index(Request $request, string $userId): AnonymousResourceCollection
    {
        $this->assertUuid($userId, 'userId');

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
                ->paginate(20),
        );
    }

    /**
     * Формат идентификатора проверяем до БД: не-UUID → 422, а не 500.
     */
    private function assertUuid(string $value, string $key): void
    {
        if (! Str::isUuid($value)) {
            throw ValidationException::withMessages([
                $key => 'Некорректный идентификатор.',
            ]);
        }
    }
}
