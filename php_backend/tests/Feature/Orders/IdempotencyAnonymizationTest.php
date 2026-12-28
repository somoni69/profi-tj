<?php

declare(strict_types=1);

use App\Modules\Auth\Models\User;
use App\Modules\Auth\Services\AccountService;
use App\Modules\Billing\Contracts\WalletServiceInterface;
use App\Modules\Billing\Models\Wallet;
use App\Modules\Catalog\Models\Category;
use App\Modules\Catalog\Models\City;
use App\Modules\Orders\Models\IdempotencyRecord;
use App\Modules\Orders\Models\Order;
use App\Modules\Orders\Models\OrderBid;
use Illuminate\Support\Facades\Queue;
use Illuminate\Support\Facades\Storage;
use Illuminate\Support\Str;
use Tests\Feature\Specialist\Support\CreatesMasters;

/*
| Записи Idempotency-Key хранят ответ целиком: телефон, адрес, координаты.
| После удаления аккаунта они не должны переживать обезличивание.
*/

beforeEach(function (): void {
    Queue::fake();
    Storage::fake('public_media');

    $this->category = Category::factory()->create([
        'lead_price_tjs' => '5.00',
        'contact_open_price_tjs' => '10.00',
    ]);
    $this->city = City::factory()->create();
});

function savedResponses(): string
{
    return IdempotencyRecord::query()->get()
        ->map(fn (IdempotencyRecord $record): string => (string) json_encode($record->response_body, JSON_UNESCAPED_UNICODE))
        ->implode("\n");
}

it('erases the saved order response of a deleted client', function (): void {
    $client = User::factory()->create(['phone' => '+992900111222']);

    $this->actingAs($client, 'sanctum')->postJson('/api/v1/orders', [
        'category_id' => $this->category->id,
        'city_id' => $this->city->id,
        'title' => 'Починить кран',
        'description' => 'Течёт на кухне',
        'address_text' => 'Рудаки 10, кв. 5',
        'latitude' => 38.5598,
        'longitude' => 68.787,
        'urgency' => 'today',
    ], ['Idempotency-Key' => 'order-key-0001'])->assertCreated();

    expect(savedResponses())->toContain('+992900111222')->toContain('Рудаки 10');

    app(AccountService::class)->deleteAccount($client);

    expect(savedResponses())->not->toContain('+992900111222')
        ->not->toContain('Рудаки 10');
});

it('erases the phone of a deleted master from responses saved for clients', function (): void {
    $master = CreatesMasters::make()->user;
    $master->update(['phone' => '+992900333444']);
    $otherMaster = CreatesMasters::make()->user;
    $otherMaster->update(['phone' => '+992900555666']);
    $client = User::factory()->create();
    $order = Order::factory()->create([
        'client_id' => $client->id,
        'category_id' => $this->category->id,
        'city_id' => $this->city->id,
    ]);

    $bids = [];

    foreach ([$master, $otherMaster] as $index => $bidder) {
        app(WalletServiceInterface::class)->creditTopup($bidder, '100.00', (string) Str::uuid7(), 'test');
        $bids[$index] = OrderBid::factory()->create(['order_id' => $order->id, 'specialist_id' => $bidder->id]);

        $this->actingAs($client, 'sanctum')
            ->postJson("/api/v1/orders/{$order->id}/open-contact", ['bid_id' => $bids[$index]->id], ['Idempotency-Key' => "open-key-000{$index}"])
            ->assertOk();
    }

    expect(savedResponses())->toContain('+992900333444');

    app(AccountService::class)->deleteAccount($master);

    // Чужая запись остаётся: повтор по ней по-прежнему идемпотентен.
    expect(savedResponses())->not->toContain('+992900333444')
        ->toContain('+992900555666');

    $this->actingAs($client, 'sanctum')
        ->postJson("/api/v1/orders/{$order->id}/open-contact", ['bid_id' => $bids[1]->id], ['Idempotency-Key' => 'open-key-0001'])
        ->assertOk()
        ->assertHeader('Idempotent-Replay', 'true');

    // Повтор по удалённому мастеру не падает, не списывает и телефона не отдаёт.
    $this->actingAs($client, 'sanctum')
        ->postJson("/api/v1/orders/{$order->id}/open-contact", ['bid_id' => $bids[0]->id], ['Idempotency-Key' => 'open-key-0000'])
        ->assertOk()
        ->assertJsonPath('data.specialist_phone', null);

    expect(Wallet::query()->where('user_id', $otherMaster->id)->value('balance_tjs'))->toEqual('90.00');
});
