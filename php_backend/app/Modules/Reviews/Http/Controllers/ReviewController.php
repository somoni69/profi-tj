<?php

declare(strict_types=1);

namespace App\Modules\Reviews\Http\Controllers;

use App\Modules\Reviews\Http\Requests\StoreReviewRequest;
use App\Modules\Reviews\Http\Resources\ReviewResource;
use App\Modules\Reviews\Models\Review;
use App\Modules\Reviews\Services\ReviewService;
use App\Modules\Specialist\Contracts\SpecialistDirectory;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;
use Illuminate\Support\Str;

class ReviewController
{
    public function __construct(
        private readonly ReviewService $reviews,
        private readonly SpecialistDirectory $specialists,
    ) {}

    /**
     * POST /orders/{order}/reviews — отзыв клиента на завершённый заказ.
     */
    public function store(StoreReviewRequest $request, string $order): JsonResponse
    {
        // Не-UUID в пути — 404 без обращения к БД (единая семантика с Orders/
        // Chat/Specialist): на PostgreSQL такой id даёт SQLSTATE 22P02 (500).
        $this->assertUuid($order);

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
        $this->assertUuid($userId);

        // Как и анкета: только одобренный активный мастер.
        abort_unless($this->specialists->isPublished($userId), 404, 'Мастер не найден.');

        return ReviewResource::collection(
            Review::query()
                ->where('specialist_id', $userId)
                ->whereNull('hidden_at')
                ->with('client:id,name')
                ->orderByDesc('created_at')
                ->orderByDesc('id')
                ->paginate(20),
        );
    }

    /**
     * Формат идентификатора проверяем до БД: не-UUID → 404, а не 500.
     * Семантика единая с остальными path-идентификаторами (whereUuid в
     * Orders/Chat/admin, SpecialistController::show): несуществующий или
     * некорректный id неотличим от отсутствующего объекта.
     */
    private function assertUuid(string $value): void
    {
        abort_unless(Str::isUuid($value), 404);
    }
}
