<?php

declare(strict_types=1);

namespace App\Modules\Reviews\Listeners;

use App\Modules\Auth\Events\AccountDeleted;
use App\Modules\Reviews\Models\Review;

/**
 * Обезличивание отзывов удалённого клиента (api-contract.md:16):
 * текст комментария удаляется, оценка остаётся (рейтинг мастера —
 * бизнес-данные, не ПДн удалённого пользователя).
 */
class AnonymizeReviewsOnAccountDeleted
{
    public function handle(AccountDeleted $event): void
    {
        Review::query()->where('client_id', $event->user->id)->update(['comment' => null]);
    }
}
