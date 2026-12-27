<?php

declare(strict_types=1);

use App\Enums\BidStatus;
use App\Enums\OrderStatus;
use App\Modules\Auth\Models\User;
use App\Modules\Billing\Contracts\WalletServiceInterface;
use App\Modules\Catalog\Models\Category;
use App\Modules\Catalog\Models\City;
use App\Modules\Orders\Jobs\SendPushJob;
use App\Modules\Orders\Models\IdempotencyRecord;
use App\Modules\Orders\Models\Order;
use App\Modules\Orders\Models\OrderAttachment;
use App\Modules\Orders\Models\OrderBid;
use App\Modules\Orders\Services\IdempotencyStore;
use App\Modules\Orders\Services\OrderService;
use App\Modules\Reviews\Models\Review;
use App\Modules\Specialist\Models\SpecialistService;
use Illuminate\Contracts\Filesystem\Filesystem;
use Illuminate\Database\Events\TransactionRolledBack;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Event;
use Illuminate\Support\Facades\Queue;
use Illuminate\Support\Facades\Storage;
use Illuminate\Validation\ValidationException;
use Tests\Feature\Orders\Support\FakeWalletService;
use Tests\Feature\Specialist\Support\CreatesMasters;

beforeEach(function (): void {
    $this->wallet = new FakeWalletService;
    $this->app->instance(WalletServiceInterface::class, $this->wallet);

    Queue::fake();

    $this->client = User::factory()->create();
    $this->category = Category::factory()->create();
    $this->order = Order::factory()->create([
        'client_id' => $this->client->id,
        'category_id' => $this->category->id,
    ]);
    $this->master = CreatesMasters::make()->user;
    SpecialistService::factory()->create(['user_id' => $this->master->id, 'category_id' => $this->category->id]);
});

it('creates nothing and removes uploaded files when a photo cannot be stored', function (): void {
    $deleted = [];

    $disk = Mockery::mock(Filesystem::class);
    $disk->shouldReceive('putFileAs')->twice()->andReturn('orders/ok.jpg', false);
    $disk->shouldReceive('delete')->once()->andReturnUsing(function (array $keys) use (&$deleted): bool {
        $deleted = $keys;

        return true;
    });
    Storage::set('public_media', $disk);

    $attributes = [
        'category_id' => $this->category->id,
        'city_id' => City::factory()->create()->id,
        'title' => 'Заказ с фото',
        'description' => 'Описание',
        'urgency' => 'today',
    ];
    $photos = [UploadedFile::fake()->image('a.jpg'), UploadedFile::fake()->image('b.jpg')];

    expect(fn () => app(OrderService::class)->create($this->client, $attributes, $photos))
        ->toThrow(ValidationException::class);

    expect(Order::query()->where('title', 'Заказ с фото')->count())->toBe(0)
        ->and(OrderAttachment::query()->count())->toBe(0)
        ->and($deleted)->toBe(['orders/ok.jpg']);
});

it('pushes bidders on cancel and the chosen master on complete', function (): void {
    OrderBid::factory()->create(['order_id' => $this->order->id, 'specialist_id' => $this->master->id]);

    app(OrderService::class)->cancel($this->client, $this->order);

    Queue::assertPushed(SendPushJob::class, fn (SendPushJob $job): bool => $job->user->id === $this->master->id
        && $job->data['type'] === 'order_cancelled');

    $working = Order::factory()->create([
        'client_id' => $this->client->id,
        'status' => OrderStatus::InProgress,
        'chosen_specialist_id' => $this->master->id,
    ]);

    app(OrderService::class)->complete($this->client, $working);

    Queue::assertPushed(SendPushJob::class, fn (SendPushJob $job): bool => $job->user->id === $this->master->id
        && $job->data['type'] === 'order_completed');
});

it('hides orders of a blocked or deleted client and rejects bids on them', function (string $state): void {
    $state === 'blocked'
        ? $this->client->update(['status' => 'blocked'])
        : $this->client->delete();

    $this->actingAs($this->master, 'sanctum')
        ->getJson('/api/v1/orders/feed')
        ->assertOk()
        ->assertJsonCount(0, 'data');

    $this->actingAs($this->master, 'sanctum')
        ->postJson('/api/v1/orders/'.$this->order->id.'/bids', ['message' => 'Приеду'])
        ->assertStatus(422)
        ->assertJsonValidationErrors(['order']);

    expect($this->wallet->callsOf('chargeForBid'))->toBe([]);
})->with(['blocked', 'deleted']);

it('does not let the client pick a blocked master', function (string $action): void {
    $bid = OrderBid::factory()->create([
        'order_id' => $this->order->id,
        'specialist_id' => $this->master->id,
        'status' => BidStatus::Sent,
    ]);
    $this->master->update(['status' => 'blocked']);

    $this->actingAs($this->client, 'sanctum')
        ->postJson('/api/v1/orders/'.$this->order->id.'/'.$action, ['bid_id' => $bid->id])
        ->assertStatus(422)
        ->assertJsonValidationErrors(['bid_id']);

    expect($this->wallet->callsOf('chargeForContactOpen'))->toBe([])
        ->and($this->order->refresh()->status)->toBe(OrderStatus::Published);
})->with(['choose', 'open-contact']);

it('tells only the owner whether the order has a review', function (): void {
    $url = '/api/v1/orders/'.$this->order->id;

    $this->actingAs($this->client, 'sanctum')
        ->getJson($url)
        ->assertOk()
        ->assertJsonPath('data.has_review', false);

    Review::factory()->create([
        'order_id' => $this->order->id,
        'client_id' => $this->client->id,
        'specialist_id' => $this->master->id,
    ]);

    $this->actingAs($this->client, 'sanctum')
        ->getJson($url)
        ->assertOk()
        ->assertJsonPath('data.has_review', true);

    $this->actingAs($this->master, 'sanctum')
        ->getJson($url)
        ->assertOk()
        ->assertJsonMissingPath('data.has_review');
});

it('replays the winner when a parallel retry loses on a business check', function (): void {
    $payload = ['order_id' => $this->order->id];

    // Запись «победителя» появляется после отката проигравшей транзакции.
    $inserted = false;
    Event::listen(TransactionRolledBack::class, function () use (&$inserted, $payload): void {
        if ($inserted) {
            return;
        }
        $inserted = true;

        IdempotencyRecord::query()->create([
            'user_id' => $this->master->id,
            'idempotency_key' => hash('sha256', IdempotencyStore::OP_BID.'|race-key-0001'),
            'operation' => IdempotencyStore::OP_BID,
            'fingerprint' => IdempotencyStore::fingerprint(IdempotencyStore::OP_BID, $payload),
            'http_status' => 201,
            'response_body' => ['data' => ['id' => 'winner']],
            'created_at' => now(),
        ]);
    });

    $outcome = app(IdempotencyStore::class)->once(
        $this->master,
        'race-key-0001',
        IdempotencyStore::OP_BID,
        $payload,
        fn (): array => throw ValidationException::withMessages(['bid' => 'Вы уже откликнулись на этот заказ.']),
    );

    expect($outcome->replay)->toBeTrue()
        ->and($outcome->body['data']['id'])->toBe('winner');
});
