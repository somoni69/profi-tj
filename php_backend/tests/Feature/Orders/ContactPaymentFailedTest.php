<?php

declare(strict_types=1);

use App\Enums\BidStatus;
use App\Enums\OrderStatus;
use App\Modules\Auth\Models\User;
use App\Modules\Billing\Contracts\WalletServiceInterface;
use App\Modules\Billing\Models\WalletTransaction;
use App\Modules\Catalog\Models\Category;
use App\Modules\Notifications\Models\UserNotification;
use App\Modules\Orders\Models\IdempotencyRecord;
use App\Modules\Orders\Models\Order;
use App\Modules\Orders\Models\OrderBid;
use App\Support\Contracts\PushNotifierInterface;
use Illuminate\Support\Str;
use Tests\Feature\Admin\FakePushNotifier;
use Tests\Feature\Specialist\Support\CreatesMasters;

/*
| У мастера не хватает денег на открытие контакта: клиент получает 422, а
| мастер — запись в ленте и push, иначе он не узнает, что теряет заказ.
| Кошелёк настоящий, очередь sync: проверяется весь путь после отката.
*/

beforeEach(function (): void {
    $this->push = new FakePushNotifier;
    $this->app->instance(PushNotifierInterface::class, $this->push);

    $this->client = User::factory()->create();
    $this->order = Order::factory()->create([
        'client_id' => $this->client->id,
        'category_id' => Category::factory()->create(['contact_open_price_tjs' => '10.00'])->id,
        'title' => 'Течёт кран',
    ]);
    $this->master = CreatesMasters::make()->user;
    $this->bid = OrderBid::factory()->create([
        'order_id' => $this->order->id,
        'specialist_id' => $this->master->id,
        'status' => BidStatus::Sent,
    ]);

    $this->tap = fn (string $action, array $headers = []) => $this->actingAs($this->client, 'sanctum')
        ->postJson('/api/v1/orders/'.$this->order->id.'/'.$action, ['bid_id' => $this->bid->id], $headers);
});

it('tells the master that the balance is too low and keeps 422 for the client', function (string $action, array $headers): void {
    ($this->tap)($action, $headers)
        ->assertStatus(422)
        ->assertJsonPath('errors.bid_id.0', 'Мастер не может оплатить открытие контакта: на его балансе недостаточно средств.');

    $entry = UserNotification::query()->where('user_id', $this->master->id)->sole();

    expect($entry->type)->toBe('contact_payment_failed')
        ->and($entry->body)->toContain('Течёт кран')
        ->and($entry->data)->toBe(['order_id' => $this->order->id, 'bid_id' => $this->bid->id])
        ->and($this->push->sent)->toHaveCount(1)
        ->and($this->push->sent[0]['user_id'])->toBe($this->master->id)
        ->and($this->push->sent[0]['data']['type'])->toBe('contact_payment_failed')
        // Само действие откатилось целиком.
        ->and($this->order->fresh()->status)->toBe(OrderStatus::Published)
        ->and($this->bid->fresh()->status)->toBe(BidStatus::Sent)
        ->and(WalletTransaction::query()->count())->toBe(0)
        ->and(IdempotencyRecord::query()->count())->toBe(0);
})->with([
    'choose' => ['choose', []],
    'open-contact' => ['open-contact', []],
    'open-contact with a key' => ['open-contact', ['Idempotency-Key' => 'contact-fail-0001']],
]);

it('does not spam the master on repeated taps but reminds the next day', function (): void {
    ($this->tap)('choose')->assertStatus(422);
    ($this->tap)('choose')->assertStatus(422);
    ($this->tap)('open-contact')->assertStatus(422);
    ($this->tap)('open-contact', ['Idempotency-Key' => 'contact-fail-0002'])->assertStatus(422);

    expect(UserNotification::query()->where('user_id', $this->master->id)->count())->toBe(1)
        ->and($this->push->sent)->toHaveCount(1);

    $this->travel(1)->days();

    ($this->tap)('choose')->assertStatus(422);

    expect(UserNotification::query()->where('user_id', $this->master->id)->count())->toBe(2)
        ->and($this->push->sent)->toHaveCount(2);
});

it('writes the warning in the language of the master', function (): void {
    $this->master->update(['locale' => 'tg']);

    ($this->tap)('choose')->assertStatus(422);

    expect(UserNotification::query()->where('user_id', $this->master->id)->sole()->title)->toBe('Тавозунро пур кунед');
});

it('lets the client choose the same master after a top-up', function (): void {
    ($this->tap)('choose')->assertStatus(422);

    app(WalletServiceInterface::class)->creditTopup($this->master, '50.00', (string) Str::uuid7(), 'test');

    ($this->tap)('choose')->assertOk()->assertJsonPath('data.status', 'accepted');
});
