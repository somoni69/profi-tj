<?php

declare(strict_types=1);

use App\Enums\BidStatus;
use App\Modules\Auth\Models\User;
use App\Modules\Billing\Contracts\WalletServiceInterface;
use App\Modules\Orders\Models\Order;
use App\Modules\Orders\Models\OrderBid;
use App\Modules\Orders\Services\OrderService;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Queue;
use Tests\Feature\Orders\Support\FakeWalletService;

/*
| Порядок блокировок: заказ → отклики → кошельки по id мастера. Одинаковый
| порядок во всех путях исключает взаимную блокировку в PostgreSQL.
*/

beforeEach(function (): void {
    Queue::fake();

    $this->wallet = new FakeWalletService;
    $this->app->instance(WalletServiceInterface::class, $this->wallet);

    $this->client = User::factory()->create();
    $this->order = Order::factory()->create(['client_id' => $this->client->id]);
});

it('reads the order before touching the bids when marking them viewed', function (): void {
    OrderBid::factory()->create(['order_id' => $this->order->id, 'status' => BidStatus::Sent]);

    $queries = [];
    DB::listen(function ($query) use (&$queries): void {
        $queries[] = $query->sql;
    });

    expect(app(OrderService::class)->markBidsViewed($this->order))->toBe(1)
        ->and($queries)->toHaveCount(2)
        ->and($queries[0])->toContain('from "orders"')
        ->and($queries[1])->toContain('update "order_bids"');
});

it('refunds the bids of a cancelled order in the order of master ids', function (): void {
    $masterIds = User::factory()->specialist()->count(5)->create()->pluck('id')->all();
    rsort($masterIds);

    $bidByMaster = [];
    foreach ($masterIds as $masterId) {
        $bidByMaster[$masterId] = OrderBid::factory()->create([
            'order_id' => $this->order->id,
            'specialist_id' => $masterId,
            'status' => BidStatus::Sent,
        ])->id;
    }

    app(OrderService::class)->cancel($this->client, $this->order);

    ksort($bidByMaster);

    expect(array_map(fn (array $call): string => $call['args'][0], $this->wallet->callsOf('refundBid')))
        ->toBe(array_values($bidByMaster));
});
