<?php

declare(strict_types=1);

use App\Enums\PurchaseKind;
use App\Enums\PurchaseStatus;
use App\Enums\UserStatus;
use App\Modules\Auth\Models\User;
use App\Modules\Auth\Services\AccountService;
use App\Modules\Billing\Models\Purchase;
use App\Modules\Billing\Models\ResponseAccount;
use App\Modules\Billing\Models\ResponseEntry;
use App\Modules\Billing\Services\PurchaseService;
use App\Modules\Billing\Services\ResponseLedger;
use App\Modules\Chat\Models\Chat;
use App\Modules\Orders\Models\Order;
use App\Modules\Specialist\Services\SpecialistApprovalService;
use Illuminate\Support\Facades\Queue;
use Illuminate\Validation\ValidationException;
use Laravel\Sanctum\Sanctum;
use Tests\Feature\Specialist\Support\CreatesMasters;

/*
| Оплата переводом: заявка → подтверждение оператора → чат, пакет или тариф.
*/

beforeEach(function (): void {
    Queue::fake();
    config(['profi.billing.payment_details' => 'Карта 1234, Фарзод']);

    $this->operator = User::factory()->admin()->create();
    $this->master = CreatesMasters::make()->user;
    $this->client = User::factory()->create();
});

it('shows prices to a guest without payment details', function (): void {
    $this->getJson('/api/v1/plans')
        ->assertOk()
        ->assertJsonPath('data.chat_price_tjs', '5.00')
        ->assertJsonPath('data.payments_enabled', true)
        ->assertJsonPath('data.plans.0.price_tjs', '100.00')
        ->assertJsonPath('data.plans.1.price_tjs', '150.00')
        ->assertJsonPath('data.plans.2.price_tjs', '250.00')
        ->assertJsonMissingPath('data.payment_details');
});

it('opens a chat with a master only after the payment is confirmed', function (): void {
    Sanctum::actingAs($this->client);

    $this->postJson('/api/v1/chats', ['specialist_id' => $this->master->id])->assertStatus(402);

    $id = $this->postJson('/api/v1/purchases', ['kind' => 'chat', 'specialist_id' => $this->master->id])
        ->assertCreated()
        ->assertJsonPath('data.amount_tjs', '5.00')
        ->assertJsonPath('data.status', 'pending')
        ->json('data.id');

    // Повторное нажатие не создаёт вторую заявку.
    $this->postJson('/api/v1/purchases', ['kind' => 'chat', 'specialist_id' => $this->master->id])
        ->assertCreated()
        ->assertJsonPath('data.id', $id);

    $this->postJson('/api/v1/chats', ['specialist_id' => $this->master->id])->assertStatus(402);

    app(PurchaseService::class)->markPaid(Purchase::query()->findOrFail($id), $this->operator);

    $chatId = $this->postJson('/api/v1/chats', ['specialist_id' => $this->master->id])
        ->assertOk()
        ->assertJsonPath('data.order_id', null)
        ->json('data.id');

    $this->getJson('/api/v1/chats')
        ->assertOk()
        ->assertJsonPath('data.0.id', $chatId)
        ->assertJsonPath('data.0.order', null);

    $this->postJson("/api/v1/chats/{$chatId}/messages", ['body' => 'Мой номер 900 12 34 56'])->assertCreated();

    // Второй раз платить не за что.
    $this->postJson('/api/v1/purchases', ['kind' => 'chat', 'specialist_id' => $this->master->id])->assertStatus(422);
});

it('lets the client write for free to a master who has already responded', function (): void {
    $order = Order::factory()->create(['client_id' => $this->client->id]);
    $chat = Chat::factory()->create([
        'order_id' => $order->id,
        'client_id' => $this->client->id,
        'specialist_id' => $this->master->id,
    ]);

    Sanctum::actingAs($this->client);

    $this->postJson('/api/v1/chats', ['specialist_id' => $this->master->id])
        ->assertOk()
        ->assertJsonPath('data.id', $chat->id);
});

it('credits a paid pack exactly once', function (): void {
    Sanctum::actingAs($this->master);
    $id = $this->postJson('/api/v1/purchases', ['kind' => 'responses', 'plan_code' => 'usto_plus'])
        ->assertCreated()
        ->assertJsonPath('data.amount_tjs', '150.00')
        ->json('data.id');

    $purchase = Purchase::query()->findOrFail($id);
    $service = app(PurchaseService::class);
    $service->markPaid($purchase, $this->operator);

    // Устаревшая модель ещё «pending»: второе подтверждение останавливает база.
    expect(fn () => $service->markPaid($purchase, $this->operator))->toThrow(ValidationException::class);

    expect(CreatesMasters::responsesLeft($this->master))->toBe(15)
        ->and(ResponseEntry::query()->count())->toBe(1);

    $this->getJson('/api/v1/purchases')
        ->assertOk()
        ->assertJsonPath('data.responses_left', 15)
        ->assertJsonPath('data.payment_details', 'Карта 1234, Фарзод');
});

it('gives nothing for a rejected purchase', function (): void {
    $purchase = Purchase::factory()->create(['user_id' => $this->master->id]);
    app(PurchaseService::class)->reject($purchase, $this->operator, 'Перевод не пришёл');

    expect($purchase->fresh()->status)->toBe(PurchaseStatus::Rejected)
        ->and(ResponseAccount::query()->count())->toBe(0);
});

it('refuses purchases while payment details are not set', function (): void {
    config(['profi.billing.payment_details' => null]);
    Sanctum::actingAs($this->master);

    $this->postJson('/api/v1/purchases', ['kind' => 'responses', 'plan_code' => 'usto'])->assertStatus(503);

    expect(Purchase::query()->count())->toBe(0);
});

it('does not sell a pack before the profile is approved', function (): void {
    $this->master->specialistProfile->forceFill(['approved_at' => null])->save();
    Sanctum::actingAs($this->master);

    $this->postJson('/api/v1/purchases', ['kind' => 'responses', 'plan_code' => 'usto'])->assertStatus(422);
});

it('gives a company unlimited responses for the agreed term', function (): void {
    Sanctum::actingAs($this->master);
    $id = $this->postJson('/api/v1/purchases', ['kind' => 'company', 'comment' => 'ҶДММ Сохтмон'])
        ->assertCreated()
        ->assertJsonPath('data.amount_tjs', null)
        ->json('data.id');

    $purchase = Purchase::query()->findOrFail($id);
    $service = app(PurchaseService::class);

    expect(fn () => $service->markPaid($purchase, $this->operator))->toThrow(ValidationException::class);

    $service->markPaid($purchase, $this->operator, '700.00', 30);

    $ledger = app(ResponseLedger::class);
    $order = Order::factory()->create();
    $ledger->spendForOrder($this->master->id, $order->id);

    expect(ResponseEntry::query()->count())->toBe(0)
        ->and(ResponseAccount::query()->findOrFail($this->master->id)->companyActive())->toBeTrue();
});

it('does not open a paid chat with a master hidden from clients', function (Closure $hide): void {
    $purchase = Purchase::factory()->create([
        'user_id' => $this->client->id,
        'kind' => PurchaseKind::Chat,
        'plan_code' => null,
        'responses' => null,
        'specialist_id' => $this->master->id,
        'amount_tjs' => '5.00',
    ]);
    $hide($this->master);

    expect(fn () => app(PurchaseService::class)->markPaid($purchase, $this->operator))
        ->toThrow(ValidationException::class);

    // Заявка осталась неразобранной: оператор отклонит её и вернёт деньги.
    expect(Chat::query()->count())->toBe(0)
        ->and($purchase->fresh()->status)->toBe(PurchaseStatus::Pending);
})->with([
    'заблокирован' => [fn (User $master) => $master->update(['status' => UserStatus::Blocked])],
    'анкета отклонена' => [fn (User $master) => app(SpecialistApprovalService::class)->decline($master->id, 'Жалобы')],
    'аккаунт удалён' => [fn (User $master) => app(AccountService::class)->deleteAccount($master)],
]);
