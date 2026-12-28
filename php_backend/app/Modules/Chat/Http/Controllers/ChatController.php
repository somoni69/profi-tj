<?php

declare(strict_types=1);

namespace App\Modules\Chat\Http\Controllers;

use App\Modules\Chat\Http\Requests\SendChatMessageRequest;
use App\Modules\Chat\Http\Resources\ChatMessageResource;
use App\Modules\Chat\Http\Resources\ChatResource;
use App\Modules\Chat\Models\Chat;
use App\Modules\Chat\Services\ChatService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;

class ChatController
{
    public function __construct(
        private readonly ChatService $chats,
    ) {}

    /**
     * GET /chats — чаты, где auth-пользователь клиент или мастер (пагинация).
     * Необязательные фильтры specialist_id / order_id сужают список внутри
     * participant-scope: клиент находит тред мастера или заказа одним
     * запросом вместо обхода страниц.
     */
    public function index(Request $request): AnonymousResourceCollection
    {
        $filters = $request->validate([
            'specialist_id' => ['nullable', 'uuid'],
            'order_id' => ['nullable', 'uuid'],
        ]);

        return ChatResource::collection(
            $this->chats->listForUser(
                $request->user(),
                specialistId: $filters['specialist_id'] ?? null,
                orderId: $filters['order_id'] ?? null,
            )->withQueryString(),
        );
    }

    /**
     * POST /chats — написать мастеру из анкеты. Первый раз — платно: 402,
     * пока оператор не подтвердит оплату (POST /purchases, kind=chat).
     */
    public function open(Request $request): JsonResponse
    {
        $data = $request->validate(['specialist_id' => ['required', 'uuid']]);
        $chat = $this->chats->findBetween($request->user()->id, $data['specialist_id']);

        if ($chat === null) {
            return response()->json([
                'message' => 'Чтобы написать мастеру, оплатите чат один раз.',
                'errors' => ['chat' => ['Чат с этим мастером ещё не оплачен.']],
            ], 402);
        }

        return response()->json(['data' => ['id' => $chat->id, 'order_id' => $chat->order_id]]);
    }

    /**
     * GET /chats/{chat}/messages — пагинация; входящие помечаются read.
     */
    public function messages(Request $request, Chat $chat): AnonymousResourceCollection
    {
        return ChatMessageResource::collection(
            $this->chats->messagesFor($chat, $request->user()),
        );
    }

    /**
     * POST /chats/{chat}/messages — отправка сообщения + push собеседнику.
     */
    public function storeMessage(SendChatMessageRequest $request, Chat $chat): JsonResponse
    {
        $body = $request->validated('body');

        $message = $this->chats->sendMessage(
            $chat,
            $request->user(),
            is_string($body) ? $body : null,
            $request->file('attachment'),
        );

        return ChatMessageResource::make($message)
            ->response()
            ->setStatusCode(201);
    }
}
