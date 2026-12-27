<?php

declare(strict_types=1);

use App\Enums\UserStatus;
use App\Modules\Auth\Models\User;
use App\Modules\Catalog\Models\Category;
use App\Modules\Orders\Models\Order;
use App\Modules\Reviews\Models\Report;
use App\Modules\Verification\Models\PassportVerification;
use Laravel\Sanctum\Sanctum;

it('rejects an application token even for an admin', function (): void {
    $admin = User::factory()->admin()->create();
    $token = $admin->createToken('api', ['api'])->plainTextToken;

    $this->withToken($token)->getJson('/api/v1/admin/desk')->assertForbidden();
});

it('rejects a guest and a client on the admin desk', function (): void {
    $this->getJson('/api/v1/admin/desk')->assertUnauthorized();

    Sanctum::actingAs(User::factory()->create());

    $this->getJson('/api/v1/admin/desk')->assertForbidden();
});

it('does not create a user and refuses a non-admin otp', function (): void {
    $phone = '+992900000088';

    $this->postJson('/api/v1/admin/otp', ['phone' => $phone])->assertAccepted();

    $this->postJson('/api/v1/admin/verify', [
        'phone' => $phone,
        'code' => '1111',
    ])->assertForbidden();

    expect(User::query()->where('phone', $phone)->exists())->toBeFalse();
});

it('issues a token only to an active panel user', function (): void {
    $admin = User::factory()->admin()->create();

    $this->postJson('/api/v1/admin/otp', ['phone' => $admin->phone])->assertAccepted();

    $verified = $this->postJson('/api/v1/admin/verify', [
        'phone' => $admin->phone,
        'code' => '1111',
    ])->assertOk();

    expect($verified->json('data.role'))->toBe('admin')
        ->and($verified->json('data.token'))->not->toBeEmpty();

    $token = $verified->json('data.token');

    $this->withToken($token)->getJson('/api/v1/admin/me')
        ->assertOk()
        ->assertJsonPath('data.phone', $admin->phone);

    $this->withToken($token)->postJson('/api/v1/admin/logout')->assertNoContent();
    expect($admin->fresh()->tokens()->count())->toBe(0);
    $this->app['auth']->forgetGuards();
    $this->withToken($token)->getJson('/api/v1/admin/me')->assertUnauthorized();
});

it('hides phones and write actions from a moderator', function (): void {
    $client = User::factory()->create(['phone' => '+992900111222', 'name' => 'Клиент Тест']);
    Order::factory()->create(['client_id' => $client->id, 'title' => 'Починить кран']);

    Sanctum::actingAs(User::factory()->create(['role' => 'moderator']), ['panel']);

    $desk = $this->getJson('/api/v1/admin/desk')->assertOk();

    expect($desk->json('data.role'))->toBe('moderator')
        ->and($desk->json('data.users'))->toBe([])
        ->and($desk->json('data.orders.0.title'))->toBe('Починить кран')
        ->and($desk->getContent())->not->toContain('+992900111222');

    $this->postJson("/api/v1/admin/users/{$client->id}/block")->assertForbidden();
});

it('lets an admin block a client and hides the phone from the order list', function (): void {
    $client = User::factory()->create(['phone' => '+992900111333']);
    $order = Order::factory()->create(['client_id' => $client->id]);
    $category = Category::factory()->create(['is_active' => true]);

    Sanctum::actingAs(User::factory()->admin()->create(), ['panel']);

    $desk = $this->getJson('/api/v1/admin/desk')->assertOk();
    expect(json_encode($desk->json('data.orders')))->not->toContain('+992900111333')
        ->and(collect($desk->json('data.users'))->pluck('phone'))->toContain('+992900111333');

    $this->postJson("/api/v1/admin/users/{$client->id}/block")->assertOk();
    expect($client->fresh()->status)->toBe(UserStatus::Blocked);

    $this->postJson("/api/v1/admin/orders/{$order->id}/cancel")->assertOk();
    expect($order->fresh()->status->value)->toBe('cancelled');

    $this->patchJson("/api/v1/admin/categories/{$category->id}", ['active' => false])->assertOk();
    expect($category->fresh()->is_active)->toBeFalse();
});

it('returns totals for every desk collection beyond the limit', function (): void {
    Sanctum::actingAs(User::factory()->admin()->create(), ['panel']);

    $before = User::query()->count();
    User::factory()->count(51)->create();

    $desk = $this->getJson('/api/v1/admin/desk')->assertOk();

    expect($desk->json('data.totals'))->toHaveKeys([
        'users', 'categories', 'orders', 'verifications', 'reports', 'leads', 'requests', 'invoices', 'ledger',
    ])
        ->and($desk->json('data.totals.users'))->toBe($before + 51)
        ->and(count($desk->json('data.users')))->toBe(50);
});

it('records which admin resolved a report', function (): void {
    $admin = User::factory()->admin()->create();
    $report = Report::factory()->create();

    Sanctum::actingAs($admin, ['panel']);

    $this->postJson("/api/v1/admin/reports/{$report->id}/resolve")->assertOk();

    expect($report->fresh()->resolved_by)->toBe($admin->id)
        ->and($report->fresh()->status->value)->toBe('resolved');
});

it('keeps an old pending verification visible behind fifty newer decided ones', function (): void {
    $old = PassportVerification::factory()->create(['created_at' => now()->subDays(30)]);
    PassportVerification::factory()->count(50)->create(['status' => 'approved']);

    Sanctum::actingAs(User::factory()->admin()->create(), ['panel']);

    $this->getJson('/api/v1/admin/desk')
        ->assertOk()
        ->assertJsonCount(50, 'data.verifications')
        ->assertJsonPath('data.verifications.0.id', $old->id);
});
