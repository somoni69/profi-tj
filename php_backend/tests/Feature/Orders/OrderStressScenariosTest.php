<?php

declare(strict_types=1);

use App\Enums\BidStatus;
use App\Enums\OrderStatus;
use App\Modules\Auth\Models\User;
use App\Modules\Billing\Models\ResponseAccount;
use App\Modules\Billing\Models\ResponseEntry;
use App\Modules\Catalog\Models\Category;
use App\Modules\Orders\Models\Order;
use App\Modules\Orders\Models\OrderBid;
use App\Modules\Orders\Services\OrderService;
use App\Modules\Specialist\Models\SpecialistProfile;
use App\Modules\Specialist\Models\SpecialistService;
use Illuminate\Support\Facades\Queue;
use Illuminate\Validation\ValidationException;
use Tests\Feature\Specialist\Support\CreatesMasters;

/*
| Стресс-сценарии заказа на настоящем счётчике откликов, в одном процессе.
|
| Гонку изображает устаревшая модель Order: по её статусу действие ещё
| разрешено, остановить должна проверка свежих данных из базы. Отказ не
| меняет ни историю откликов, ни остатки, ни статусы.
*/

beforeEach(function (): void {
    Queue::fake();

    $this->orders = app(OrderService::class);
    $this->client = User::factory()->create();
    $this->category = Category::factory()->create();
    $this->order = Order::factory()->create([
        'client_id' => $this->client->id,
        'category_id' => $this->category->id,
    ]);

    // Мастер с нужной услугой и 10 откликами.
    $this->makeMaster = function (): User {
        $master = CreatesMasters::make()->user;
        SpecialistService::factory()->create(['user_id' => $master->id, 'category_id' => $this->category->id]);
        CreatesMasters::giveResponses($master, 10);

        return $master;
    };

    $this->bidder = fn (): OrderBid => $this->orders->createBid(
        ($this->makeMaster)(),
        $this->order,
        ['message' => 'Приеду сегодня'],
    );

    $this->state = fn (): array => [
        'ledger' => ResponseEntry::query()->toBase()->orderBy('id')->pluck('id')->all(),
        'accounts' => ResponseAccount::query()->toBase()->orderBy('user_id')->pluck('responses_left', 'user_id')->all(),
        'bids' => OrderBid::query()->toBase()->orderBy('id')->pluck('status', 'id')->all(),
        'order' => Order::query()->toBase()->where('id', $this->order->id)->value('status'),
    ];

    $this->assertRejected = function (Closure $action): void {
        $before = ($this->state)();

        expect($action)->toThrow(ValidationException::class);
        expect(($this->state)())->toBe($before);
    };

    $this->leftOf = fn (OrderBid $bid): int => CreatesMasters::responsesLeft($bid->specialist_id);

    // Остаток каждого мастера равен сумме строк его истории.
    $this->assertLedgerIsSound = function (): void {
        foreach (ResponseAccount::query()->get() as $account) {
            expect($account->responses_left)
                ->toBe((int) ResponseEntry::query()->where('user_id', $account->user_id)->sum('delta'));
        }
    };
});

it('rejects every action on an order that was cancelled in the meantime', function (string $action): void {
    $bid = ($this->bidder)();
    $newcomer = ($this->makeMaster)();
    $stale = $this->order->fresh();
    $this->orders->cancel($this->client, $this->order->fresh());

    ($this->assertRejected)(fn () => match ($action) {
        'choose' => $this->orders->choose($this->client, $stale, $bid->id),
        'open-contact' => $this->orders->openContact($this->client, $stale, $bid->id),
        'cancel' => $this->orders->cancel($this->client, $stale),
        'bid' => $this->orders->createBid($newcomer, $stale, ['message' => 'Могу завтра']),
    });

    expect(($this->leftOf)($bid))->toBe(10);
    ($this->assertLedgerIsSound)();
})->with(['choose', 'open-contact', 'cancel', 'bid']);

it('rejects completing an order that was cancelled in the meantime', function (): void {
    $bid = ($this->bidder)();
    $this->orders->choose($this->client, $this->order->fresh(), $bid->id);
    $stale = $this->order->fresh();
    $this->orders->cancel($this->client, $this->order->fresh());

    ($this->assertRejected)(fn () => $this->orders->complete($this->client, $stale));

    expect(SpecialistProfile::query()->findOrFail($bid->specialist_id)->completed_orders_count)->toBe(0)
        // Бесплатно: отклики не списываются.
        ->and(($this->leftOf)($bid))->toBe(10);
    ($this->assertLedgerIsSound)();
});

it('rejects a second choice made from a stale screen', function (bool $sameBid): void {
    $first = ($this->bidder)();
    $second = ($this->bidder)();
    $stale = $this->order->fresh();
    $this->orders->choose($this->client, $this->order->fresh(), $first->id);

    ($this->assertRejected)(
        fn () => $this->orders->choose($this->client, $stale, $sameBid ? $first->id : $second->id)
    );

    expect($this->order->fresh()->chosen_specialist_id)->toBe($first->specialist_id)
        ->and(($this->leftOf)($first))->toBe(10)
        ->and(($this->leftOf)($second))->toBe(10);
    ($this->assertLedgerIsSound)();
})->with([true, false]);

it('does not auto-cancel an order whose master was chosen in the meantime', function (): void {
    $bid = ($this->bidder)();
    $stale = $this->order->fresh();
    $this->orders->choose($this->client, $this->order->fresh(), $bid->id);

    ($this->assertRejected)(fn () => $this->orders->cancelStale($stale));

    expect($this->order->fresh()->status)->toBe(OrderStatus::InProgress);
});

it('rejects cancelling an order that was completed in the meantime', function (): void {
    $bid = ($this->bidder)();
    $loser = ($this->bidder)();
    $this->orders->choose($this->client, $this->order->fresh(), $bid->id);
    $stale = $this->order->fresh();
    $this->orders->complete($this->client, $this->order->fresh());

    ($this->assertRejected)(fn () => $this->orders->cancel($this->client, $stale));

    expect($loser->fresh()->status)->toBe(BidStatus::Rejected);
});

it('places thirty bids without charging responses', function (): void {
    $bids = collect(range(1, 30))->map(fn (): OrderBid => ($this->bidder)());

    $this->orders->choose($this->client, $this->order->fresh(), $bids->get(7)->id);
    $this->orders->cancel($this->client, $this->order->fresh());

    expect($this->order->fresh()->bids_count)->toBe(30)
        ->and(ResponseEntry::query()->where('delta', -1)->count())->toBe(0);
    ($this->assertLedgerIsSound)();

    foreach ($bids as $bid) {
        expect(($this->leftOf)($bid))->toBe(10);
    }
});

it('places a bid with zero responses left using the real ledger', function (): void {
    $master = CreatesMasters::make()->user;
    SpecialistService::factory()->create(['user_id' => $master->id, 'category_id' => $this->category->id]);

    $bid = $this->orders->placeBid($master, $this->order, ['message' => 'Готов без оплаты']);

    expect($bid->exists)->toBeTrue()
        ->and($this->order->fresh()->bids_count)->toBe(1)
        ->and(ResponseAccount::query()->count())->toBe(0)
        ->and(ResponseEntry::query()->count())->toBe(0);
});
