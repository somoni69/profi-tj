<?php

declare(strict_types=1);

namespace App\Modules\Reviews\Services;

use App\Enums\OrderStatus;
use App\Enums\ReportReason;
use App\Enums\ReportStatus;
use App\Modules\Auth\Models\User;
use App\Modules\Orders\Models\Order;
use App\Modules\Reviews\Events\ReviewCreated;
use App\Modules\Reviews\Models\Report;
use App\Modules\Reviews\Models\Review;
use Illuminate\Database\UniqueConstraintViolationException;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\ValidationException;

/**
 * Отзывы по завершённым заказам + UGC-жалобы (wave-2, агент H).
 */
class ReviewService
{
    /**
     * Отзыв клиента на свой завершённый заказ, один раз (UNIQUE order_id).
     * Мастер = chosen_specialist_id заказа.
     */
    public function createForOrder(Order $order, User $client, int $rating, ?string $comment): Review
    {
        abort_unless($order->client_id === $client->id, 403, 'Отзыв может оставить только заказчик этого заказа.');

        if ($order->status !== OrderStatus::Completed) {
            throw ValidationException::withMessages([
                'order' => 'Отзыв можно оставить только на завершённый заказ.',
            ]);
        }

        if ($order->chosen_specialist_id === null) {
            throw ValidationException::withMessages([
                'order' => 'У заказа нет выбранного мастера.',
            ]);
        }

        if ($order->review()->exists()) {
            throw ValidationException::withMessages([
                'order' => 'Отзыв на этот заказ уже оставлен.',
            ]);
        }

        try {
            /** @var Review $review */
            $review = DB::transaction(function () use ($order, $client, $rating, $comment): Review {
                $review = Review::query()->create([
                    'order_id' => $order->id,
                    'specialist_id' => $order->chosen_specialist_id,
                    'client_id' => $client->id,
                    'rating' => $rating,
                    'comment' => $comment,
                ]);

                ReviewCreated::dispatch($review);

                return $review;
            });
        } catch (UniqueConstraintViolationException) {
            // Гонка параллельных запросов: UNIQUE(order_id) уже сработал.
            throw ValidationException::withMessages([
                'order' => 'Отзыв на этот заказ уже оставлен.',
            ]);
        }

        return $review;
    }

    /**
     * Жалоба UGC (user|order|review), доступна гостю (reporter = null).
     * Валидация morph-цели и «на себя» — в StoreReportRequest;
     * здесь только создание pending-жалобы.
     *
     * @param  array{reportable_type: string, reportable_id: string, reason: string, comment?: string|null}  $data
     */
    public function createReport(?User $reporter, array $data): Report
    {
        return Report::query()->create([
            'reporter_id' => $reporter?->id,
            'reportable_type' => $data['reportable_type'],
            'reportable_id' => $data['reportable_id'],
            'reason' => ReportReason::from($data['reason']),
            'comment' => $data['comment'] ?? null,
            'status' => ReportStatus::Pending,
        ]);
    }
}
