<?php

declare(strict_types=1);

use App\Modules\Auth\Models\User;
use App\Modules\Catalog\Models\Category;
use App\Modules\Orders\Models\Order;
use App\Modules\Orders\Models\OrderBid;
use App\Modules\Orders\Services\OrderService;
use App\Modules\Specialist\Models\SpecialistService;
use Illuminate\Support\Facades\Queue;
use Tests\Feature\Specialist\Support\CreatesMasters;

/*
| Категорию отключили, когда заказ уже живёт: клиент доводит его до
| конца, а новые отклики закрыты.
*/

beforeEach(function (): void {
    Queue::fake();

    $this->client = User::factory()->create();
    $this->category = Category::factory()->create();
    $this->order = Order::factory()->create([
        'client_id' => $this->client->id,
        'category_id' => $this->category->id,
    ]);

    $this->makeMaster = function (): User {
        $master = CreatesMasters::make()->user;
        SpecialistService::factory()->create(['user_id' => $master->id, 'category_id' => $this->category->id]);
        CreatesMasters::giveResponses($master, 10);

        return $master;
    };
});

it('keeps contacts and choosing available after the category is disabled', function (string $action, string $status): void {
    $master = ($this->makeMaster)();
    $bid = app(OrderService::class)->createBid($master, $this->order, ['message' => 'Приеду']);

    $this->category->update(['is_active' => false]);

    $this->actingAs($this->client, 'sanctum')
        ->postJson('/api/v1/orders/'.$this->order->id.'/'.$action, ['bid_id' => $bid->id])
        ->assertOk()
        ->assertJsonPath('data.status', $status);

    // Один отклик за заказ, контакт бесплатный.
    expect(CreatesMasters::responsesLeft($master))->toBe(9);
})->with([
    ['choose', 'accepted'],
    ['open-contact', 'contacts_exchanged'],
]);

it('still rejects new bids in a disabled category', function (): void {
    $master = ($this->makeMaster)();
    $this->category->update(['is_active' => false]);

    $this->actingAs($master, 'sanctum')
        ->postJson('/api/v1/orders/'.$this->order->id.'/bids', ['message' => 'Приеду'])
        ->assertStatus(422);

    expect(OrderBid::query()->count())->toBe(0)
        ->and(CreatesMasters::responsesLeft($master))->toBe(10);
});
