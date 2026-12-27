<?php

declare(strict_types=1);

namespace App\Modules\Notifications\Http\Controllers;

use App\Modules\Notifications\Http\Requests\ReadNotificationsRequest;
use App\Modules\Notifications\Http\Resources\NotificationResource;
use App\Modules\Notifications\Models\UserNotification;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;

/**
 * Лента уведомлений: каждый видит и отмечает только свои записи.
 */
class NotificationController
{
    /**
     * GET /notifications — свежие сверху; ?unread=1 — только непрочитанные.
     * Чтение списка ничего не отмечает: для этого есть POST /notifications/read.
     */
    public function index(Request $request): AnonymousResourceCollection
    {
        $request->validate(['unread' => ['nullable', 'boolean']]);

        $notifications = $this->own($request)
            ->when($request->boolean('unread'), fn (Builder $query) => $query->whereNull('read_at'))
            ->orderByDesc('created_at')
            ->orderByDesc('id')
            ->paginate(20)
            ->withQueryString();

        return NotificationResource::collection($notifications);
    }

    public function unreadCount(Request $request): JsonResponse
    {
        return response()->json([
            'data' => ['unread' => $this->own($request)->whereNull('read_at')->count()],
        ]);
    }

    /**
     * POST /notifications/read — отметить выбранные, без ids — все.
     * Чужие id молча пропускаются: по ответу не узнать, что они существуют.
     */
    public function read(ReadNotificationsRequest $request): JsonResponse
    {
        $ids = $request->validated('ids');

        $read = $this->own($request)
            ->whereNull('read_at')
            ->when(is_array($ids), fn (Builder $query) => $query->whereKey($ids))
            ->update(['read_at' => now()]);

        return response()->json(['data' => ['read' => $read]]);
    }

    /**
     * @return Builder<UserNotification>
     */
    private function own(Request $request): Builder
    {
        return UserNotification::query()->where('user_id', $request->user()->id);
    }
}
