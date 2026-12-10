<?php

declare(strict_types=1);

namespace App\Modules\Chat\Services;

use App\Modules\Auth\Models\User;
use App\Modules\Chat\Contracts\ChatServiceInterface;
use App\Modules\Chat\DTOs\BidChat;
use App\Modules\Chat\Models\Chat;
use App\Modules\Chat\Models\ChatMessage;
use App\Support\Contracts\PushNotifierInterface;
use Illuminate\Contracts\Pagination\LengthAwarePaginator;
use Illuminate\Database\UniqueConstraintViolationException;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;

/**
 * Бизнес-логика чатов (wave-2, агент H).
 *
 * Кросс-модульные эффекты:
 * - открывает чат по DTO отклика (order, client, specialist);
 * - push второму участнику через PushNotifierInterface (реализация модуля D).
 */
class ChatService implements ChatServiceInterface
{
    public function __construct(
        private readonly PushNotifierInterface $pushNotifier,
    ) {}

    /**
     * Идемпотентное открытие чата по отклику: UNIQUE(order_id, specialist_id).
     */
    public function openForBid(BidChat $bid): Chat
    {
        try {
            return Chat::query()->firstOrCreate(
                [
                    'order_id' => $bid->orderId,
                    'specialist_id' => $bid->specialistId,
                ],
                [
                    'client_id' => $bid->clientId,
                ],
            );
        } catch (UniqueConstraintViolationException) {
            // Гонка параллельных откликов: чат уже создан — возвращаем его.
            return Chat::query()
                ->where('order_id', $bid->orderId)
                ->where('specialist_id', $bid->specialistId)
                ->firstOrFail();
        }
    }

    /**
     * Чаты пользователя (как клиента или как мастера), свежие сверху.
     * unread_count — входящие сообщения без read_at.
     *
     * @return LengthAwarePaginator<int, Chat>
     */
    public function listForUser(User $user, int $perPage = 20, ?string $specialistId = null, ?string $orderId = null): LengthAwarePaginator
    {
        return Chat::query()
            ->where(fn ($q) => $q->where('client_id', $user->id)->orWhere('specialist_id', $user->id))
            // Точечный поиск треда (экран «Написать мастеру» / кнопка на заказе):
            // фильтры накладываются ПОВЕРХ participant-scope, поэтому чужой
            // тред по известному specialist_id/order_id не утечёт — просто
            // получится пустой список. Клиенту не приходится обходить все
            // страницы GET /chats в поисках треда нужного заказа.
            ->when($specialistId !== null, fn ($q) => $q->where('specialist_id', $specialistId))
            ->when($orderId !== null, fn ($q) => $q->where('order_id', $orderId))
            ->with([
                'order:id,title',
                'client:id,name,avatar_url',
                'specialist:id,name,avatar_url',
                'lastMessage',
            ])
            ->withCount([
                'messages as unread_count' => fn ($q) => $q
                    ->where('sender_id', '!=', $user->id)
                    ->whereNull('read_at'),
            ])
            // last_message_at NULL у чатов, открытых платным откликом, до первого
            // сообщения. Драйверы сортируют NULL по-разному: SQLite — в конец
            // при DESC, PostgreSQL — в начало (аудит H2), из-за чего пустые чаты
            // в проде навсегда залипали наверху списка. NULLS LAST поддерживают
            // оба драйвера (SQLite ≥ 3.30), поэтому порядок одинаковый.
            ->orderByRaw('last_message_at DESC NULLS LAST')
            ->orderByDesc('id')
            ->paginate($perPage);
    }

    /**
     * Пагинация сообщений чата (свежие сверху).
     * Входящие сообщения помечаются прочитанными (read_at = now).
     *
     * @return LengthAwarePaginator<int, ChatMessage>
     */
    public function messagesFor(Chat $chat, User $user, int $perPage = 20): LengthAwarePaginator
    {
        $this->assertParticipant($chat, $user);

        $chat->messages()
            ->where('sender_id', '!=', $user->id)
            ->whereNull('read_at')
            ->update(['read_at' => now()]);

        return $chat->messages()
            ->orderByDesc('created_at')
            ->orderByDesc('id')
            ->paginate($perPage);
    }

    /**
     * Отправка сообщения: создание + last_message_at + push второму участнику.
     */
    public function sendMessage(Chat $chat, User $sender, string $body): ChatMessage
    {
        $this->assertParticipant($chat, $sender);

        $message = DB::transaction(function () use ($chat, $sender, $body): ChatMessage {
            $message = $chat->messages()->create([
                'sender_id' => $sender->id,
                'body' => $body,
            ]);

            $chat->update(['last_message_at' => $message->created_at]);

            return $message;
        });

        $recipient = $this->interlocutor($chat, $sender);
        $tg = ($recipient->locale ?? 'ru') === 'tg';

        $this->pushNotifier->send(
            $recipient,
            $tg ? 'Паёми нав' : 'Новое сообщение',
            Str::limit($body, 100),
            [
                'type' => 'chat_message',
                'chat_id' => $chat->id,
                'order_id' => $chat->order_id,
            ],
        );

        return $message;
    }

    public function isParticipant(Chat $chat, User $user): bool
    {
        return $chat->client_id === $user->id || $chat->specialist_id === $user->id;
    }

    public function assertParticipant(Chat $chat, User $user): void
    {
        // Чужой чат — как будто не существует: 404, а не 403 (B-L1).
        abort_unless($this->isParticipant($chat, $user), 404, 'Чат не найден.');
    }

    /**
     * Второй участник чата (собеседник).
     */
    public function interlocutor(Chat $chat, User $user): User
    {
        if ($chat->client_id === $user->id) {
            return $chat->specialist ?? $chat->specialist()->withTrashed()->firstOrFail();
        }

        return $chat->client ?? $chat->client()->withTrashed()->firstOrFail();
    }
}
