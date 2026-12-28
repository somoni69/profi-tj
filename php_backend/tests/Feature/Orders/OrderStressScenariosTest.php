<?php

declare(strict_types=1);

use App\Enums\BidStatus;
use App\Enums\OrderStatus;
use App\Enums\WalletTransactionType;
use App\Modules\Auth\Models\User;
use App\Modules\Billing\Contracts\WalletServiceInterface;
use App\Modules\Billing\Models\Wallet;
use App\Modules\Billing\Models\WalletTransaction;
use App\Modules\Billing\Support\Money;
use App\Modules\Catalog\Models\Category;
use App\Modules\Orders\Contracts\RefundExpiredBids;
use App\Modules\Orders\Models\Order;
use App\Modules\Orders\Models\OrderBid;
use App\Modules\Orders\Services\OrderService;
use App\Modules\Specialist\Models\SpecialistProfile;
use App\Modules\Specialist\Models\SpecialistService;
use Illuminate\Support\Collection;
use Illuminate\Support\Facades\Queue;
use Illuminate\Support\Str;
use Illuminate\Validation\ValidationException;
use Tests\Feature\Specialist\Support\CreatesMasters;

/*
| Стресс-сценарии заказа на настоящем кошельке, в одном процессе.
|
| Гонку изображает устаревшая модель Order: по её статусу действие ещё
| разрешено, остановить должна проверка свежих данных из базы. Отказ не
| меняет ни ledger, ни кошельки, ни статусы.
*/

beforeEach(function (): void {
    Queue::fake();

    $this->orders = app(OrderService::class);
    $this->client = User::factory()->create();
    $this->category = Category::factory()->create([
        'lead_price_tjs' => '5.00',
        'contact_open_price_tjs' => '10.00',
    ]);
    $this->order = Order::factory()->create([
        'client_id' => $this->client->id,
        'category_id' => $this->category->id,
    ]);

    // Мастер с нужной услугой и 100 сомони на балансе.
    $this->makeMaster = function (): User {
        $master = CreatesMasters::make()->user;
        SpecialistService::factory()->create(['user_id' => $master->id, 'category_id' => $this->category->id]);
        app(WalletServiceInterface::class)->creditTopup($master, '100.00', (string) Str::uuid7(), 'test');

        return $master;
    };

    $this->bidder = fn (): OrderBid => $this->orders->createBid(
        ($this->makeMaster)(),
        $this->order,
        ['message' => 'Приеду сегодня'],
    );

    $this->state = fn (): array => [
        'ledger' => WalletTransaction::query()->toBase()->orderBy('id')->pluck('id')->all(),
        'wallets' => Wallet::query()->toBase()->orderBy('user_id')->pluck('balance_tjs', 'user_id')->all(),
        'bids' => OrderBid::query()->toBase()->orderBy('id')->pluck('status', 'id')->all(),
        'order' => Order::query()->toBase()->where('id', $this->order->id)->value('status'),
    ];

    $this->assertRejected = function (Closure $action): void {
        $before = ($this->state)();

        expect($action)->toThrow(ValidationException::class);
        expect(($this->state)())->toBe($before);
    };

    $this->balanceOf = fn (OrderBid $bid): string => Wallet::query()
        ->where('user_id', $bid->specialist_id)
        ->sole()
        ->balance_tjs;

    // Баланс каждого кошелька равен сумме его строк, и ни одно списание или
    // возврат не проведены мастеру дважды.
    $this->assertLedgerIsSound = function (): void {
        $rows = WalletTransaction::query()->get()->groupBy('user_id');

        foreach (Wallet::query()->get() as $wallet) {
            /** @var Collection<int, WalletTransaction> $own */
            $own = $rows->get($wallet->user_id);

            expect(Money::toCents($wallet->balance_tjs) + Money::toCents($wallet->bonus_balance_tjs))
                ->toBe($own->sum(fn (WalletTransaction $row): int => Money::toCents($row->amount_tjs)));

            $operations = $own->map(
                fn (WalletTransaction $row): string => $row->type->value.':'.$row->reference_type.':'.$row->reference_id
            );

            expect($operations->unique()->count())->toBe($operations->count())
                ->and($own->where('type', WalletTransactionType::BidRefund)->count())->toBeLessThanOrEqual(1);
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

    expect(($this->balanceOf)($bid))->toBe('100.00');
    ($this->assertLedgerIsSound)();
})->with(['choose', 'open-contact', 'cancel', 'bid']);

it('rejects completing an order that was cancelled in the meantime', function (): void {
    $bid = ($this->bidder)();
    $this->orders->choose($this->client, $this->order->fresh(), $bid->id);
    $stale = $this->order->fresh();
    $this->orders->cancel($this->client, $this->order->fresh());

    ($this->assertRejected)(fn () => $this->orders->complete($this->client, $stale));

    expect(SpecialistProfile::query()->findOrFail($bid->specialist_id)->completed_orders_count)->toBe(0)
        // Контакт открыт выбором: отмена деньги не возвращает.
        ->and(($this->balanceOf)($bid))->toBe('85.00');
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
        ->and(($this->balanceOf)($first))->toBe('85.00')
        ->and(($this->balanceOf)($second))->toBe('95.00');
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

it('settles thirty bids exactly once', function (string $scenario): void {
    $bids = collect(range(1, 30))->map(fn (): OrderBid => ($this->bidder)());
    $lucky = $bids->get(7);

    expect($this->order->fresh()->bids_count)->toBe(30)
        ->and(WalletTransaction::query()->where('type', WalletTransactionType::BidCharge)->count())->toBe(30);
    ($this->assertLedgerIsSound)();

    if ($scenario === 'choose') {
        // Выбор, возврат отклонённым по расписанию, потом отмена.
        $this->orders->choose($this->client, $this->order->fresh(), $lucky->id);
        ($this->assertLedgerIsSound)();

        $this->travel(49)->hours();
        expect(app(RefundExpiredBids::class)->run(48))->toBe(['refunded' => 29, 'failed' => 0]);
        ($this->assertLedgerIsSound)();
    } else {
        // Один контакт открыт, затем отмена.
        $this->orders->openContact($this->client, $this->order->fresh(), $lucky->id);
    }

    $this->orders->cancel($this->client, $this->order->fresh());
    ($this->assertRejected)(fn () => $this->orders->cancel($this->client, $this->order->fresh()));

    // Крон после отмены уже ничего не находит.
    $this->travel(49)->hours();
    expect(app(RefundExpiredBids::class)->run(48))->toBe(['refunded' => 0, 'failed' => 0]);

    ($this->assertLedgerIsSound)();

    foreach ($bids as $bid) {
        expect(($this->balanceOf)($bid))->toBe($bid->is($lucky) ? '85.00' : '100.00');
    }

    // Пополнения 30 + отклики 30 + один контакт + возвраты 29.
    expect(WalletTransaction::query()->count())->toBe(90)
        ->and(OrderBid::query()->where('status', BidStatus::Refunded)->count())->toBe(29);
})->with(['choose', 'cancel']);
