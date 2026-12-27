<?php

declare(strict_types=1);

use App\Enums\AdminRole;
use App\Filament\Resources\CategoryResource;
use App\Filament\Resources\MasterLeadResource;
use App\Filament\Resources\OrderResource;
use App\Filament\Resources\OrderResource\Pages\ViewOrder;
use App\Filament\Resources\OrderResource\RelationManagers\BidsRelationManager;
use App\Filament\Resources\PassportVerificationResource;
use App\Filament\Resources\PaymentInvoiceResource;
use App\Filament\Resources\ReportResource;
use App\Filament\Resources\UserResource;
use App\Filament\Resources\WalletTransactionResource;
use App\Modules\Auth\Models\User;
use App\Modules\Orders\Models\Order;
use App\Modules\Orders\Models\OrderBid;
use App\Modules\Reviews\Models\Report;
use Livewire\Livewire;

/*
| Роли в админке (долг M15): users.role вместо одного флага is_admin.
|
| client/specialist — доступа в панель нет; moderator — только модерация
| (жалобы, заказы) на просмотр, без пользователей/финансов и без действий;
| admin — всё.
*/

/**
 * Пользователь с заданной ролью в админке.
 */
function roleUser(string $role): User
{
    return User::factory()->create(['role' => $role]);
}

it('derives is_admin from the role', function (): void {
    $admin = User::factory()->admin()->create();

    expect($admin->role)->toBe(AdminRole::Admin)
        ->and($admin->is_admin)->toBeTrue()
        ->and(roleUser('moderator')->is_admin)->toBeFalse()
        ->and(roleUser('specialist')->is_admin)->toBeFalse()
        ->and(User::factory()->create()->is_admin)->toBeFalse();
});

it('gives a fresh user the client role', function (): void {
    $user = User::factory()->create();

    expect($user->role)->toBe(AdminRole::Client)
        ->and($user->fresh()->role)->toBe(AdminRole::Client);
});

it('promotes the role when is_admin is written directly (путь make:admin)', function (): void {
    $user = User::factory()->create();

    $user->forceFill(['is_admin' => true])->save();

    expect($user->fresh()->role)->toBe(AdminRole::Admin)
        ->and($user->fresh()->is_admin)->toBeTrue();

    $this->assertDatabaseHas('users', ['id' => $user->id, 'is_admin' => true, 'role' => 'admin']);
});

it('keeps the legacy is_admin column in sync with the role', function (): void {
    $moderator = roleUser('moderator');

    $this->assertDatabaseHas('users', ['id' => $moderator->id, 'is_admin' => false]);

    $moderator->forceFill(['role' => AdminRole::Admin])->save();

    $this->assertDatabaseHas('users', ['id' => $moderator->id, 'is_admin' => true]);
    expect($moderator->fresh()->is_admin)->toBeTrue();
});

it('forbids clients and specialists from the admin panel', function (string $role): void {
    $this->actingAs(roleUser($role));

    $this->get('/admin')->assertForbidden();
})->with([
    'client' => 'client',
    'specialist' => 'specialist',
]);

it('forbids a blocked moderator', function (): void {
    $moderator = roleUser('moderator');
    $moderator->forceFill(['status' => 'blocked'])->save();

    $this->actingAs($moderator->fresh());

    $this->get('/admin')->assertForbidden();
});

it('lets a moderator open the panel and the moderation queue', function (): void {
    $this->actingAs(roleUser('moderator'));

    $this->get('/admin')->assertOk();
    $this->get(ReportResource::getUrl('index'))->assertOk();
    $this->get(OrderResource::getUrl('index'))->assertOk();
});

it('hides users and finance from a moderator', function (string $resource): void {
    $this->actingAs(roleUser('moderator'));

    $this->get($resource::getUrl('index'))->assertForbidden();
})->with([
    'users' => UserResource::class,
    'wallet transactions' => WalletTransactionResource::class,
    'payment invoices' => PaymentInvoiceResource::class,
    'passport verifications' => PassportVerificationResource::class,
    'master leads' => MasterLeadResource::class,
    'categories' => CategoryResource::class,
]);

it('lets an admin open every resource', function (string $resource): void {
    $this->actingAs(User::factory()->admin()->create());

    $this->get($resource::getUrl('index'))->assertOk();
})->with([
    'users' => UserResource::class,
    'wallet transactions' => WalletTransactionResource::class,
    'payment invoices' => PaymentInvoiceResource::class,
    'passport verifications' => PassportVerificationResource::class,
    'master leads' => MasterLeadResource::class,
    'categories' => CategoryResource::class,
    'orders' => OrderResource::class,
    'reports' => ReportResource::class,
]);

it('hides destructive actions from a moderator', function (): void {
    $order = Order::factory()->create();
    $report = Report::factory()->create();

    $this->actingAs(roleUser('moderator'));

    $this->get(OrderResource::getUrl('view', ['record' => $order]))
        ->assertOk()
        ->assertDontSee('Отменить заказ');

    $this->get(ReportResource::getUrl('view', ['record' => $report]))
        ->assertOk()
        ->assertDontSee('Удовлетворить')
        ->assertDontSee('Отклонить');
});

it('hides a specialist phone on a bid from a moderator', function (): void {
    $specialist = User::factory()->specialist()->create(['phone' => '+992900777001']);
    $order = Order::factory()->create();
    $bid = OrderBid::factory()->create([
        'order_id' => $order->id,
        'specialist_id' => $specialist->id,
    ]);

    $this->actingAs(roleUser('moderator'));

    Livewire::test(BidsRelationManager::class, [
        'ownerRecord' => $order,
        'pageClass' => ViewOrder::class,
    ])
        ->assertOk()
        ->assertCanSeeTableRecords([$bid])
        ->assertCanNotRenderTableColumn('specialist.phone')
        ->assertDontSee('+992900777001');
});

it('shows a specialist phone on a bid to an admin', function (): void {
    $specialist = User::factory()->specialist()->create(['phone' => '+992900777002']);
    $order = Order::factory()->create();
    OrderBid::factory()->create([
        'order_id' => $order->id,
        'specialist_id' => $specialist->id,
    ]);

    $this->actingAs(User::factory()->admin()->create());

    Livewire::test(BidsRelationManager::class, [
        'ownerRecord' => $order,
        'pageClass' => ViewOrder::class,
    ])
        ->assertOk()
        ->assertCanRenderTableColumn('specialist.phone')
        ->assertSee('+992900777002');
});

it('hides the client phone and address from a moderator', function (): void {
    $client = User::factory()->create();
    $order = Order::factory()->create([
        'client_id' => $client->id,
        'address_text' => 'ул. Секретная 7',
    ]);

    $this->actingAs(roleUser('moderator'));

    $this->get(OrderResource::getUrl('view', ['record' => $order]))
        ->assertOk()
        ->assertDontSee($client->phone)
        ->assertDontSee('ул. Секретная 7');
});

it('hides phones on a report from a moderator', function (): void {
    $target = User::factory()->create();
    $reporter = User::factory()->create();
    $report = Report::factory()->create([
        'reporter_id' => $reporter->id,
        'reportable_type' => 'user',
        'reportable_id' => $target->id,
    ]);

    $this->actingAs(roleUser('moderator'));

    $this->get(ReportResource::getUrl('view', ['record' => $report]))
        ->assertOk()
        ->assertDontSee($target->phone)
        ->assertDontSee($reporter->phone);
});

it('shows the reported user phone to an admin', function (): void {
    $target = User::factory()->create();
    $report = Report::factory()->create([
        'reportable_type' => 'user',
        'reportable_id' => $target->id,
    ]);

    $this->actingAs(User::factory()->admin()->create());

    $this->get(ReportResource::getUrl('view', ['record' => $report]))
        ->assertOk()
        ->assertSee($target->phone);
});

it('shows the client phone and address to an admin', function (): void {
    $client = User::factory()->create();
    $order = Order::factory()->create([
        'client_id' => $client->id,
        'address_text' => 'ул. Секретная 7',
    ]);

    $this->actingAs(User::factory()->admin()->create());

    $this->get(OrderResource::getUrl('view', ['record' => $order]))
        ->assertOk()
        ->assertSee($client->phone)
        ->assertSee('ул. Секретная 7');
});

it('shows destructive actions to an admin', function (): void {
    $order = Order::factory()->create();
    $report = Report::factory()->create();

    $this->actingAs(User::factory()->admin()->create());

    $this->get(OrderResource::getUrl('view', ['record' => $order]))
        ->assertOk()
        ->assertSee('Отменить заказ');

    $this->get(ReportResource::getUrl('view', ['record' => $report]))
        ->assertOk()
        ->assertSee('Удовлетворить');
});

it('shows only moderation sections in the moderator navigation', function (): void {
    $this->actingAs(roleUser('moderator'));

    $this->get('/admin')
        ->assertOk()
        ->assertSee('Жалобы')
        ->assertSee('Заказы')
        ->assertDontSee('Ledger (операции)')
        ->assertDontSee('Инвойсы')
        ->assertDontSee('/admin/passport-verifications')
        ->assertDontSee('Предрегистрации');
});

it('hides kyc and finance stats from a moderator', function (): void {
    $this->actingAs(roleUser('moderator'));

    $this->get('/admin')
        ->assertOk()
        ->assertSee('Заказы за сегодня')
        ->assertSee('Открытые жалобы')
        ->assertDontSee('Пополнения за сегодня')
        ->assertDontSee('Новые заявки на проверку');
});
