<?php

declare(strict_types=1);

namespace Tests\Feature\Orders\Support;

use App\Modules\Chat\Contracts\ChatServiceInterface;
use App\Modules\Chat\DTOs\BidChat;
use App\Modules\Chat\Models\Chat;

/**
 * Фейк ChatService для тестов Orders.
 */
class FakeChatService implements ChatServiceInterface
{
    /** @var array<int, string> specialist ids */
    public array $openedFor = [];

    public function openForBid(BidChat $bid): Chat
    {
        $this->openedFor[] = $bid->specialistId;

        return Chat::query()->firstOrCreate(
            ['order_id' => $bid->orderId, 'specialist_id' => $bid->specialistId],
            ['client_id' => $bid->clientId],
        );
    }

    public function openDirect(string $clientId, string $specialistId): Chat
    {
        return Chat::query()->firstOrCreate(['order_id' => null, 'client_id' => $clientId, 'specialist_id' => $specialistId]);
    }

    public function findBetween(string $clientId, string $specialistId): ?Chat
    {
        return Chat::query()->where('client_id', $clientId)->where('specialist_id', $specialistId)->first();
    }
}
