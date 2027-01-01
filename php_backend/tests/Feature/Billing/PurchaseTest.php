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

it('disables public billing API endpoints while service is free', function (): void {
    $this->getJson('/api/v1/plans')->assertNotFound();

    Sanctum::actingAs($this->master);
    $this->getJson('/api/v1/purchases')->assertNotFound();
    $this->postJson('/api/v1/purchases', ['kind' => 'responses', 'plan_code' => 'usto'])->assertNotFound();

    Sanctum::actingAs($this->client);
    $this->postJson('/api/v1/purchases', ['kind' => 'chat', 'specialist_id' => $this->master->id])->assertNotFound();
});

it('opens a direct chat with a published master for free', function (): void {
    Sanctum::actingAs($this->client);

    $chatId = $this->postJson('/api/v1/chats', ['specialist_id' => $this->master->id])
        ->assertOk()
        ->assertJsonPath('data.order_id', null)
        ->json('data.id');

    $this->getJson('/api/v1/chats')
        ->assertOk()
        ->assertJsonPath('data.0.id', $chatId)
        ->assertJsonPath('data.0.order', null);

    // Повторный вызов возвращает тот же чат.
    $this->postJson('/api/v1/chats', ['specialist_id' => $this->master->id])
        ->assertOk()
        ->assertJsonPath('data.id', $chatId);

    $this->postJson("/api/v1/chats/{$chatId}/messages", ['body' => 'Мой номер 900 12 34 56'])->assertCreated();
});

it('rejects opening a direct chat with a hidden master or yourself', function (): void {
    Sanctum::actingAs($this->client);

    $this->postJson('/api/v1/chats', ['specialist_id' => $this->client->id])->assertStatus(422);

    $this->master->specialistProfile->forceFill(['approved_at' => null])->save();
    $this->postJson('/api/v1/chats', ['specialist_id' => $this->master->id])->assertNotFound();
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

it('gives nothing for a rejected purchase', function (): void {
    $purchase = Purchase::factory()->create(['user_id' => $this->master->id]);
    app(PurchaseService::class)->reject($purchase, $this->operator, 'Перевод не пришёл');

    expect($purchase->fresh()->status)->toBe(PurchaseStatus::Rejected)
        ->and(ResponseAccount::query()->count())->toBe(0);
});

it('gives a company unlimited responses for the agreed term at service level', function (): void {
    $purchase = Purchase::factory()->create([
        'user_id' => $this->master->id,
        'kind' => PurchaseKind::Company,
        'plan_code' => null,
        'responses' => null,
        'amount_tjs' => null,
        'comment' => 'ҶДММ Сохтмон',
    ]);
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
