<?php

declare(strict_types=1);

use App\Enums\BidStatus;
use App\Enums\OrderStatus;
use App\Modules\Auth\Models\User;
use App\Modules\Billing\Contracts\WalletServiceInterface;
use App\Modules\Billing\Models\Wallet;
use App\Modules\Catalog\Models\Category;
use App\Modules\Catalog\Models\City;
use App\Modules\Orders\Models\Order;
use App\Modules\Orders\Models\OrderBid;
use App\Modules\Specialist\Models\SpecialistService;
use Illuminate\Support\Facades\Queue;
use Illuminate\Support\Str;
use Tests\Feature\Specialist\Support\CreatesMasters;

/*
| Денежные инварианты заказов на реальном WalletService (не фейке):
| открытый контакт не превращается в rejected и не возвращается при отмене.
*/

beforeEach(function () {
    Queue::fake();

    $this->client = User::factory()->create();
    $this->category = Category::factory()->create([
        'lead_price_tjs' => '5.00',
        'contact_open_price_tjs' => '10.00',
    ]);
    $this->city = City::factory()->create();
    $this->order = Order::factory()->create([
        'client_id' => $this->client->id,
        'category_id' => $this->category->id,
        'city_id' => $this->city->id,
        'title' => 'Установить кондиционер',
        'status' => OrderStatus::Published,
    ]);

    $this->wallets = app(WalletServiceInterface::class);
});

/**
 * Мастер с услугой в категории заказа: без неё отклик не проходит по категории (B-L6).
 */
function ordersMasterWithService(string $categoryId): User
{
    $master = CreatesMasters::make()->user;

    SpecialistService::factory()->create([
        'user_id' => $master->id,
        'category_id' => $categoryId,
    ]);

    return $master;
}

it('does not refund a master whose contacts were opened when the client picks someone else', function () {
    $opened = ordersMasterWithService($this->category->id);
    $chosen = ordersMasterWithService($this->category->id);
    $this->wallets->creditTopup($opened, '100.00', (string) Str::uuid7(), 'test');
    $this->wallets->creditTopup($chosen, '100.00', (string) Str::uuid7(), 'test');

    $openedBidId = $this->actingAs($opened, 'sanctum')
        ->postJson('/api/v1/orders/'.$this->order->id.'/bids', ['message' => 'Могу сегодня'])
        ->assertCreated()
        ->json('data.id');

    $chosenBidId = $this->actingAs($chosen, 'sanctum')
        ->postJson('/api/v1/orders/'.$this->order->id.'/bids', ['message' => 'Завтра утром'])
        ->assertCreated()
        ->json('data.id');

    $this->actingAs($this->client, 'sanctum')
        ->postJson('/api/v1/orders/'.$this->order->id.'/open-contact', ['bid_id' => $openedBidId])
        ->assertOk()
        ->assertJsonPath('data.status', 'contacts_exchanged');

    $this->actingAs($this->client, 'sanctum')
        ->postJson('/api/v1/orders/'.$this->order->id.'/choose', ['bid_id' => $chosenBidId])
        ->assertOk();

    expect(OrderBid::query()->find($openedBidId)->status)->toBe(BidStatus::ContactsExchanged)
        ->and(OrderBid::query()->find($chosenBidId)->status)->toBe(BidStatus::Accepted);

    $this->actingAs($this->client, 'sanctum')
        ->postJson('/api/v1/orders/'.$this->order->id.'/cancel')
        ->assertOk()
        ->assertJsonPath('data.status', 'cancelled');

    expect(OrderBid::query()->find($openedBidId)->status)->toBe(BidStatus::ContactsExchanged)
        ->and(OrderBid::query()->find($chosenBidId)->status)->toBe(BidStatus::Accepted)
        ->and(Wallet::query()->where('user_id', $opened->id)->first()->balance_tjs)->toBe('85.00')
        // Выбранный платит и за отклик (5), и за открытый выбором контакт (10).
        ->and(Wallet::query()->where('user_id', $chosen->id)->first()->balance_tjs)->toBe('85.00');
});

it('cancels an order without refunding a rejected bid that already paid for contacts', function () {
    $master = ordersMasterWithService($this->category->id);
    $this->wallets->creditTopup($master, '100.00', (string) Str::uuid7(), 'test');

    $bidId = $this->actingAs($master, 'sanctum')
        ->postJson('/api/v1/orders/'.$this->order->id.'/bids', ['message' => 'Выезд в Сино'])
        ->assertCreated()
        ->json('data.id');

    $this->actingAs($this->client, 'sanctum')
        ->postJson('/api/v1/orders/'.$this->order->id.'/open-contact', ['bid_id' => $bidId])
        ->assertOk();

    OrderBid::query()->whereKey($bidId)->update(['status' => BidStatus::Rejected->value]);

    $this->actingAs($this->client, 'sanctum')
        ->postJson('/api/v1/orders/'.$this->order->id.'/cancel')
        ->assertOk();

    expect(Order::query()->find($this->order->id)->status)->toBe(OrderStatus::Cancelled)
        ->and(OrderBid::query()->find($bidId)->status)->toBe(BidStatus::Rejected)
        ->and(Wallet::query()->where('user_id', $master->id)->first()->balance_tjs)->toBe('85.00');
});
