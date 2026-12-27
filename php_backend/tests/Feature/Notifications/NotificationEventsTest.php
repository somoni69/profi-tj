<?php

declare(strict_types=1);

use App\Filament\Support\PassportDecision;
use App\Modules\Auth\Models\User;
use App\Modules\Billing\Contracts\WalletServiceInterface;
use App\Modules\Catalog\Models\Category;
use App\Modules\Notifications\Models\UserNotification;
use App\Modules\Orders\Contracts\RefundExpiredBids;
use App\Modules\Orders\Jobs\SendPushJob;
use App\Modules\Orders\Models\Order;
use App\Modules\Orders\Services\OrderService;
use App\Modules\Specialist\Models\SpecialistService;
use App\Modules\Verification\Models\PassportVerification;
use Illuminate\Support\Facades\Queue;
use Illuminate\Support\Str;
use Tests\Feature\Specialist\Support\CreatesMasters;

/*
| Путь заказа на настоящем кошельке: каждое событие попадает в ленту нужного
| человека, а push уходит с тем же текстом.
*/

beforeEach(function (): void {
    Queue::fake();

    $this->client = User::factory()->create(['locale' => 'ru']);
    $this->category = Category::factory()->create(['lead_price_tjs' => '5.00', 'contact_open_price_tjs' => '10.00']);
    $this->order = Order::factory()->create([
        'client_id' => $this->client->id,
        'category_id' => $this->category->id,
        'title' => 'Течёт кран',
    ]);

    $this->makeMaster = function (string $locale): User {
        $master = CreatesMasters::make([], ['locale' => $locale])->user;
        SpecialistService::factory()->create(['user_id' => $master->id, 'category_id' => $this->category->id]);
        app(WalletServiceInterface::class)->creditTopup($master, '100.00', (string) Str::uuid7(), 'test');

        return $master;
    };

    $this->typesOf = fn (User $user): array => UserNotification::query()
        ->where('user_id', $user->id)
        ->orderBy('id')
        ->pluck('type')
        ->all();
});

it('follows an order from bids to refunds', function (): void {
    $orders = app(OrderService::class);
    $chosen = ($this->makeMaster)('ru');
    $rejected = ($this->makeMaster)('tg');

    $winning = $orders->placeBid($chosen, $this->order, ['message' => 'Приеду сегодня']);
    $orders->placeBid($rejected, $this->order, ['message' => 'Могу завтра']);
    $orders->choose($this->client, $this->order->fresh(), $winning->id);

    $this->travel(49)->hours();
    app(RefundExpiredBids::class)->run(48);
    app(RefundExpiredBids::class)->run(48);

    $orders->complete($this->client, $this->order->fresh());

    expect(($this->typesOf)($this->client))->toBe(['bid_received', 'bid_received'])
        ->and(($this->typesOf)($chosen))->toBe(['bid_accepted', 'order_completed'])
        ->and(($this->typesOf)($rejected))->toBe(['bid_rejected', 'bid_refunded']);

    $refund = UserNotification::query()->where('type', 'bid_refunded')->firstOrFail();

    // Текст — на языке получателя, ссылка ведёт на заказ.
    expect($refund->body)->toContain('5.00 сомонӣ')
        ->and($refund->data['order_id'])->toBe($this->order->id);

    Queue::assertPushed(SendPushJob::class, fn (SendPushJob $job): bool => $job->data['type'] === 'bid_refunded'
        && $job->body === $refund->body);
});

it('names the master in the client\'s entry, so it is erased with the account', function (): void {
    $master = ($this->makeMaster)('ru');

    app(OrderService::class)->placeBid($master, $this->order, ['message' => 'Приеду']);

    $entry = UserNotification::query()->where('user_id', $this->client->id)->firstOrFail();

    expect($entry->actor_id)->toBe($master->id)
        ->and($entry->body)->toContain($master->name);
});

it('records passport decisions', function (string $decision, string $type): void {
    $verification = PassportVerification::factory()->create(['status' => 'pending']);

    $decision === 'approve'
        ? PassportDecision::approve($verification)
        : PassportDecision::reject($verification, 'Фото размыто');

    expect(($this->typesOf)($verification->user))->toBe([$type]);
})->with([
    ['approve', 'verification_approved'],
    ['reject', 'verification_rejected'],
]);
