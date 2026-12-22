<?php

declare(strict_types=1);

use App\Enums\BidStatus;
use App\Enums\OrderStatus;
use App\Modules\Auth\Models\User;
use App\Modules\Billing\Contracts\WalletServiceInterface;
use App\Modules\Catalog\Models\Category;
use App\Modules\Catalog\Models\City;
use App\Modules\Chat\Contracts\ChatServiceInterface;
use App\Modules\Orders\Jobs\SendPushJob;
use App\Modules\Orders\Models\Order;
use App\Modules\Orders\Models\OrderBid;
use App\Modules\Orders\Services\OrderService;
use App\Modules\Specialist\Models\SpecialistProfile;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Queue;
use Illuminate\Validation\ValidationException;
use Tests\Feature\Orders\Support\FakeChatService;
use Tests\Feature\Orders\Support\FakeWalletService;
use Tests\Feature\Specialist\Support\CreatesMasters;

/*
| Статусные переходы: choose / open-contact / complete / cancel + refund.
*/

beforeEach(function () {
    $this->wallet = new FakeWalletService;
    $this->chat = new FakeChatService;
    $this->app->instance(WalletServiceInterface::class, $this->wallet);
    $this->app->instance(ChatServiceInterface::class, $this->chat);

    Queue::fake();

    $this->client = User::factory()->create();
    $this->order = Order::factory()->create([
        'client_id' => $this->client->id,
        'category_id' => Category::factory()->create()->id,
        'city_id' => City::factory()->create()->id,
        'title' => 'Ремонт холодильника',
    ]);

    $this->masterProfile = CreatesMasters::make();
    $this->master = $this->masterProfile->user;
    $this->bid = OrderBid::factory()->create([
        'order_id' => $this->order->id,
        'specialist_id' => $this->master->id,
        'status' => BidStatus::Sent,
    ]);
});

it('chooses a master: in_progress, accepted bid, others rejected, push', function () {
    $otherMaster = CreatesMasters::make()->user;
    $otherBid = OrderBid::factory()->create([
        'order_id' => $this->order->id,
        'specialist_id' => $otherMaster->id,
        'status' => BidStatus::Sent,
    ]);

    $response = $this->actingAs($this->client, 'sanctum')
        ->postJson('/api/v1/orders/'.$this->order->id.'/choose', ['bid_id' => $this->bid->id]);

    $response->assertOk()->assertJsonPath('data.status', 'accepted')
        ->assertJsonPath('data.specialist_phone', $this->master->phone);

    $this->order->refresh();
    expect($this->order->status)->toBe(OrderStatus::InProgress)
        ->and($this->order->chosen_specialist_id)->toBe($this->master->id)
        ->and($this->bid->refresh()->status)->toBe(BidStatus::Accepted)
        ->and($otherBid->refresh()->status)->toBe(BidStatus::Rejected);

    // Выбор открывает контакт — платит выбранный мастер.
    expect($this->wallet->callsOf('chargeForContactOpen'))->toHaveCount(1)
        ->and($this->wallet->callsOf('chargeForContactOpen')[0]['args'][0])->toBe($this->master->id);

    // Отклонённым деньги в момент выбора не возвращаются.
    expect($this->wallet->callsOf('refundBid'))->toBe([]);

    Queue::assertPushed(SendPushJob::class, function (SendPushJob $job): bool {
        return $job->user->id === $this->master->id && $job->data['type'] === 'bid_accepted';
    });
    // Отклонённому мастеру — свой push: лид он уже оплатил, молчание хуже.
    Queue::assertPushed(SendPushJob::class, function (SendPushJob $job) use ($otherMaster): bool {
        return $job->user->id === $otherMaster->id && $job->data['type'] === 'bid_rejected';
    });
});

it('loads rejected specialists in one query during choose (no N+1)', function () {
    foreach (range(1, 3) as $i) {
        $rejectedMaster = CreatesMasters::make()->user;
        OrderBid::factory()->create([
            'order_id' => $this->order->id,
            'specialist_id' => $rejectedMaster->id,
            'status' => BidStatus::Sent,
        ]);
    }

    $singleUserQueries = 0;
    DB::listen(function ($query) use (&$singleUserQueries): void {
        // Одиночная загрузка юзера по PK — признак N+1 (батч идёт через IN (...)).
        if (str_contains($query->sql, '"users"."id" = ?')) {
            $singleUserQueries++;
        }
    });

    app(OrderService::class)->choose($this->client, $this->order, $this->bid->id);

    // Только выбранный мастер ($bid->specialist): отклонённые — одним батчем по IN.
    expect($singleUserQueries)->toBe(1);
});

it('forbids choose to non-owner and validates state', function () {
    // Чужой заказ — 404, а не 403: по коду нельзя узнать, существует ли он (B-L1).
    $this->actingAs($this->master, 'sanctum')
        ->postJson('/api/v1/orders/'.$this->order->id.'/choose', ['bid_id' => $this->bid->id])
        ->assertStatus(404);

    // Чужой отклик (из другого заказа).
    $foreignBid = OrderBid::factory()->create();
    $this->actingAs($this->client, 'sanctum')
        ->postJson('/api/v1/orders/'.$this->order->id.'/choose', ['bid_id' => $foreignBid->id])
        ->assertStatus(422)
        ->assertJsonValidationErrors(['bid_id']);

    // Повторный choose в in_progress.
    $this->order->forceFill(['status' => OrderStatus::InProgress])->save();
    $this->actingAs($this->client, 'sanctum')
        ->postJson('/api/v1/orders/'.$this->order->id.'/choose', ['bid_id' => $this->bid->id])
        ->assertStatus(422)
        ->assertJsonValidationErrors(['order']);
});

it('re-checks order status under lock inside choose transaction (H3)', function () {
    // TOCTOU: модель в памяти ещё published, а в БД заказ уже закрыт
    // параллельной операцией, пока транзакция ждала блокировку.
    $staleOrder = $this->order;
    Order::query()->whereKey($this->order->id)->update(['status' => OrderStatus::Cancelled]);

    $service = app(OrderService::class);

    try {
        $service->choose($this->client, $staleOrder, $this->bid->id);
        $this->fail('Expected ValidationException was not thrown.');
    } catch (ValidationException $e) {
        expect(array_key_exists('order', $e->errors()))->toBeTrue();
    }

    expect($this->bid->refresh()->status)->toBe(BidStatus::Sent)
        ->and($staleOrder->chosen_specialist_id)->toBeNull();
});

it('opens contact: charges specialist, exchanges contacts, pushes master', function () {
    $response = $this->actingAs($this->client, 'sanctum')
        ->postJson('/api/v1/orders/'.$this->order->id.'/open-contact', ['bid_id' => $this->bid->id]);

    $response->assertOk()->assertJsonPath('data.status', 'contacts_exchanged')
        ->assertJsonPath('data.specialist_phone', $this->master->phone);

    expect($this->bid->refresh()->status)->toBe(BidStatus::ContactsExchanged);

    expect($this->wallet->callsOf('chargeForContactOpen'))->toHaveCount(1)
        ->and($this->wallet->callsOf('chargeForContactOpen')[0]['args'][0])->toBe($this->master->id);

    Queue::assertPushed(SendPushJob::class, function (SendPushJob $job): bool {
        return $job->user->id === $this->master->id && $job->data['type'] === 'contacts_exchanged';
    });

    // Телефон клиента теперь виден мастеру.
    $this->actingAs($this->master, 'sanctum')
        ->getJson('/api/v1/orders/'.$this->order->id)
        ->assertOk()
        ->assertJsonPath('data.client.phone', $this->client->phone);
});

it('does not charge twice for already exchanged contacts', function () {
    $this->bid->forceFill(['status' => BidStatus::ContactsExchanged])->save();

    $this->actingAs($this->client, 'sanctum')
        ->postJson('/api/v1/orders/'.$this->order->id.'/open-contact', ['bid_id' => $this->bid->id])
        ->assertOk()
        ->assertJsonPath('data.specialist_phone', $this->master->phone);

    expect($this->wallet->callsOf('chargeForContactOpen'))->toBe([]);
});

it('hides specialist phone before exchange and from the specialist himself', function () {
    // До обмена клиент телефон мастера не видит.
    $response = $this->actingAs($this->client, 'sanctum')
        ->getJson('/api/v1/orders/'.$this->order->id.'/bids')
        ->assertOk();
    expect($response->json('data.0'))->not->toHaveKey('specialist_phone');

    // В /bids/my телефона нет даже после обмена (мастер смотрит свои отклики).
    $this->bid->forceFill(['status' => BidStatus::ContactsExchanged])->save();
    $my = $this->actingAs($this->master, 'sanctum')
        ->getJson('/api/v1/bids/my')
        ->assertOk();
    expect($my->json('data.0'))->not->toHaveKey('specialist_phone');

    // Владелец заказа после обмена видит телефон в GET /orders/{id}.
    $this->actingAs($this->client, 'sanctum')
        ->getJson('/api/v1/orders/'.$this->order->id)
        ->assertOk()
        ->assertJsonPath('data.bids.0.specialist_phone', $this->master->phone);
});

it('returns 422 on open-contact when the specialist cannot pay (M4)', function () {
    // Списание идёт с кошелька МАСТЕРА, а вызывает его КЛИЕНТ: 402 «пополните
    // кошелёк» он исправить не может — отдаём 422 на bid_id.
    $this->wallet->insufficient = true;

    $this->actingAs($this->client, 'sanctum')
        ->postJson('/api/v1/orders/'.$this->order->id.'/open-contact', ['bid_id' => $this->bid->id])
        ->assertStatus(422)
        ->assertJsonValidationErrors(['bid_id']);

    expect($this->bid->refresh()->status)->toBe(BidStatus::Sent);
});

it('completes an in-progress order and increments master completed count', function () {
    $this->order->forceFill([
        'status' => OrderStatus::InProgress,
        'chosen_specialist_id' => $this->master->id,
    ])->save();

    $this->actingAs($this->client, 'sanctum')
        ->postJson('/api/v1/orders/'.$this->order->id.'/complete')
        ->assertOk()
        ->assertJsonPath('data.status', 'completed');

    expect($this->order->refresh()->status)->toBe(OrderStatus::Completed)
        ->and($this->masterProfile->refresh()->completed_orders_count)->toBe(1);
});

it('validates complete transitions', function () {
    // published → complete нельзя.
    $this->actingAs($this->client, 'sanctum')
        ->postJson('/api/v1/orders/'.$this->order->id.'/complete')
        ->assertStatus(422);

    // cancelled → complete нельзя.
    $this->order->forceFill(['status' => OrderStatus::Cancelled])->save();
    $this->actingAs($this->client, 'sanctum')
        ->postJson('/api/v1/orders/'.$this->order->id.'/complete')
        ->assertStatus(422);

    // Чужой клиент.
    $this->order->forceFill(['status' => OrderStatus::InProgress])->save();
    $foreign = User::factory()->create();
    $this->actingAs($foreign, 'sanctum')
        ->postJson('/api/v1/orders/'.$this->order->id.'/complete')
        ->assertStatus(404);
});

it('cancels order and refunds bids without exchanged contacts', function () {
    $exchangedBid = OrderBid::factory()->create([
        'order_id' => $this->order->id,
        'status' => BidStatus::ContactsExchanged,
    ]);

    $this->actingAs($this->client, 'sanctum')
        ->postJson('/api/v1/orders/'.$this->order->id.'/cancel')
        ->assertOk()
        ->assertJsonPath('data.status', 'cancelled');

    expect($this->order->refresh()->status)->toBe(OrderStatus::Cancelled)
        ->and($this->bid->refresh()->status)->toBe(BidStatus::Refunded)
        ->and($exchangedBid->refresh()->status)->toBe(BidStatus::ContactsExchanged);

    // Возврат только за неоткрытый отклик.
    expect($this->wallet->callsOf('refundBid'))->toHaveCount(1)
        ->and($this->wallet->callsOf('refundBid')[0]['args'])->toBe([$this->bid->id]);
});

it('cancels in-progress order: accepted bid is not refunded', function () {
    $this->order->forceFill([
        'status' => OrderStatus::InProgress,
        'chosen_specialist_id' => $this->master->id,
    ])->save();
    $this->bid->forceFill(['status' => BidStatus::Accepted])->save();

    $rejectedBid = OrderBid::factory()->create([
        'order_id' => $this->order->id,
        'status' => BidStatus::Rejected,
    ]);

    $this->actingAs($this->client, 'sanctum')
        ->postJson('/api/v1/orders/'.$this->order->id.'/cancel')
        ->assertOk();

    expect($this->bid->refresh()->status)->toBe(BidStatus::Accepted)
        ->and($rejectedBid->refresh()->status)->toBe(BidStatus::Refunded)
        ->and($this->wallet->callsOf('refundBid'))->toHaveCount(1);
});

it('validates cancel transitions and ownership', function () {
    $this->order->forceFill(['status' => OrderStatus::Completed])->save();

    $this->actingAs($this->client, 'sanctum')
        ->postJson('/api/v1/orders/'.$this->order->id.'/cancel')
        ->assertStatus(422);

    $this->order->forceFill(['status' => OrderStatus::Published])->save();
    $foreign = User::factory()->create();
    $this->actingAs($foreign, 'sanctum')
        ->postJson('/api/v1/orders/'.$this->order->id.'/cancel')
        ->assertStatus(404);

    expect($this->wallet->callsOf('refundBid'))->toBe([]);
});

it('keeps specialist profile counters intact when master has no profile yet', function () {
    $profileLess = User::factory()->specialist()->create();
    SpecialistProfile::query()->whereKey($profileLess->id)->delete();

    $this->order->forceFill([
        'status' => OrderStatus::InProgress,
        'chosen_specialist_id' => $profileLess->id,
    ])->save();

    $this->actingAs($this->client, 'sanctum')
        ->postJson('/api/v1/orders/'.$this->order->id.'/complete')
        ->assertOk();

    expect(SpecialistProfile::query()->whereKey($profileLess->id)->first()->completed_orders_count)->toBe(1);
});

it('does not increment completed count when the order left in_progress before the lock', function () {
    $this->order->forceFill([
        'status' => OrderStatus::InProgress,
        'chosen_specialist_id' => $this->master->id,
    ])->save();

    $stale = $this->order;
    Order::query()->whereKey($this->order->id)->update(['status' => OrderStatus::Completed]);

    $service = app(OrderService::class);

    try {
        $service->complete($this->client, $stale);
        $this->fail('Expected ValidationException was not thrown.');
    } catch (ValidationException $e) {
        expect(array_key_exists('order', $e->errors()))->toBeTrue();
    }

    expect($this->masterProfile->refresh()->completed_orders_count)->toBe(0)
        ->and(Order::query()->find($this->order->id)->status)->toBe(OrderStatus::Completed);
});

it('does not charge contact open when the order was cancelled before the lock', function () {
    $stale = $this->order;
    Order::query()->whereKey($this->order->id)->update(['status' => OrderStatus::Cancelled]);

    $service = app(OrderService::class);

    try {
        $service->openContact($this->client, $stale, $this->bid->id);
        $this->fail('Expected ValidationException was not thrown.');
    } catch (ValidationException $e) {
        expect(array_key_exists('order', $e->errors()))->toBeTrue();
    }

    expect($this->wallet->callsOf('chargeForContactOpen'))->toBe([])
        ->and($this->bid->refresh()->status)->toBe(BidStatus::Sent);
});

it('returns 422 on choose when the specialist cannot pay for the contact', function () {
    $this->wallet->insufficient = true;

    $this->actingAs($this->client, 'sanctum')
        ->postJson('/api/v1/orders/'.$this->order->id.'/choose', ['bid_id' => $this->bid->id])
        ->assertStatus(422)
        ->assertJsonValidationErrors(['bid_id']);

    expect($this->order->refresh()->status)->toBe(OrderStatus::Published)
        ->and($this->order->chosen_specialist_id)->toBeNull()
        ->and($this->bid->refresh()->status)->toBe(BidStatus::Sent);
});

it('does not charge on choose when the contact is already open', function () {
    $this->bid->forceFill(['status' => BidStatus::ContactsExchanged])->save();

    $this->actingAs($this->client, 'sanctum')
        ->postJson('/api/v1/orders/'.$this->order->id.'/choose', ['bid_id' => $this->bid->id])
        ->assertOk();

    expect($this->wallet->callsOf('chargeForContactOpen'))->toBe([]);
});

it('keeps an already opened contact when another master is chosen', function () {
    $openedMaster = CreatesMasters::make()->user;
    $openedBid = OrderBid::factory()->create([
        'order_id' => $this->order->id,
        'specialist_id' => $openedMaster->id,
        'status' => BidStatus::ContactsExchanged,
    ]);

    $this->actingAs($this->client, 'sanctum')
        ->postJson('/api/v1/orders/'.$this->order->id.'/choose', ['bid_id' => $this->bid->id])
        ->assertOk();

    expect($openedBid->refresh()->status)->toBe(BidStatus::ContactsExchanged)
        ->and($this->bid->refresh()->status)->toBe(BidStatus::Accepted)
        ->and($this->wallet->callsOf('refundBid'))->toBe([]);
});
