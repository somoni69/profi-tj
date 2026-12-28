<?php

declare(strict_types=1);

namespace App\Modules\Reviews\Services;

use App\Enums\OrderStatus;
use App\Enums\ReportReason;
use App\Enums\ReportStatus;
use App\Modules\Auth\Models\User;
use App\Modules\Orders\Contracts\CompletedOrderLookup;
use App\Modules\Reviews\Contracts\ReviewWriter;
use App\Modules\Reviews\Events\ReviewCreated;
use App\Modules\Reviews\Jobs\RecalculateSpecialistRating;
use App\Modules\Reviews\Models\Report;
use App\Modules\Reviews\Models\Review;
use Illuminate\Database\UniqueConstraintViolationException;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\ValidationException;

/**
 * Отзывы по завершённым заказам + UGC-жалобы (wave-2, агент H).
 */
class ReviewService implements ReviewWriter
{
    public function __construct(private readonly CompletedOrderLookup $orders) {}

    /**
     * Отзыв клиента на свой завершённый заказ, один раз (UNIQUE order_id).
     * Мастер = chosen_specialist_id заказа.
     */
    public function createForOrder(string $orderId, User $client, int $rating, ?string $comment): Review
    {
        $order = $this->orders->find($orderId);

        abort_if($order === null, 404, 'Заказ не найден.');

        abort_unless($order->clientId === $client->id, 403, 'Отзыв может оставить только заказчик этого заказа.');

        if ($order->status !== OrderStatus::Completed->value) {
            throw ValidationException::withMessages([
                'order' => 'Отзыв можно оставить только на завершённый заказ.',
            ]);
        }

        if ($order->chosenSpecialistId === null) {
            throw ValidationException::withMessages([
                'order' => 'У заказа нет выбранного мастера.',
            ]);
        }

        if (Review::query()->where('order_id', $order->id)->exists()) {
            throw ValidationException::withMessages([
                'order' => 'Отзыв на этот заказ уже оставлен.',
            ]);
        }

        try {
            /** @var Review $review */
            $review = DB::transaction(function () use ($order, $client, $rating, $comment): Review {
                return Review::query()->create([
                    'order_id' => $order->id,
                    'specialist_id' => $order->chosenSpecialistId,
                    'client_id' => $client->id,
                    'rating' => $rating,
                    'comment' => $comment,
                ]);
            });
        } catch (UniqueConstraintViolationException) {
            // Гонка параллельных запросов: UNIQUE(order_id) уже сработал.
            throw ValidationException::withMessages([
                'order' => 'Отзыв на этот заказ уже оставлен.',
            ]);
        }

        // Пересчёт рейтинга — только после коммита: очередь (config/queue.php,
        // after_commit=false) не должна увидеть не committed-состояние.
        // ReviewCreated реализует ShouldDispatchAfterCommit, поэтому и внутри
        // внешней транзакции слушатель отложится до её коммита.
        ReviewCreated::dispatch($review);

        return $review;
    }

    /**
     * Скрыть отзыв: он пропадает из анкеты и больше не влияет на рейтинг.
     * false — уже скрыт.
     */
    public function hide(Review $review): bool
    {
        $hidden = Review::query()->whereKey($review->id)->whereNull('hidden_at')->update(['hidden_at' => now()]) === 1;

        if ($hidden) {
            RecalculateSpecialistRating::dispatch($review->specialist_id)->afterCommit();
        }

        return $hidden;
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
