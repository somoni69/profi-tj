<?php

declare(strict_types=1);

namespace Tests\Feature\Orders\Support;

use App\Modules\Chat\Contracts\ChatServiceInterface;
use App\Modules\Chat\Models\Chat;
use App\Modules\Orders\Models\OrderBid;

/**
 * Фейк ChatService для тестов Orders (реальную реализацию подключает агент H).
 */
class FakeChatService implements ChatServiceInterface
{
    /** @var array<int, string> bid ids */
    public array $openedFor = [];

    public function openForBid(OrderBid $bid): Chat
    {
        $this->openedFor[] = $bid->id;

        return Chat::query()->firstOrCreate(
            ['order_id' => $bid->order_id, 'specialist_id' => $bid->specialist_id],
            ['client_id' => $bid->order->client_id],
        );
    }
}