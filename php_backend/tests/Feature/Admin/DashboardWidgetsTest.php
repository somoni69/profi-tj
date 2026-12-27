<?php

declare(strict_types=1);

use App\Filament\Widgets\LatestPassportVerifications;
use App\Filament\Widgets\StatsOverview;
use App\Modules\Auth\Models\User;
use App\Modules\Billing\Models\PaymentInvoice;
use App\Modules\Orders\Models\Order;
use App\Modules\Reviews\Models\Report;
use App\Modules\Verification\Models\PassportVerification;
use Filament\Facades\Filament;
use Laravel\Sanctum\Sanctum;
use Livewire\Livewire;

/*
| Дашборд: счётчики KYC/заказы/пополнения/жалобы + таблица последних заявок.
*/

beforeEach(function () {
    $this->actingAs(User::factory()->admin()->create());

    // 3 pending KYC + 1 approved (не считается).
    PassportVerification::factory()->count(3)->create();
    PassportVerification::factory()->create(['status' => 'approved']);

    // Сегодня созданы 3 заказа (отменённый тоже считается) + 1 вчера.
    Order::factory()->count(2)->create(['status' => 'published']);
    Order::factory()->create(['status' => 'published', 'created_at' => now()->subDay()]);
    Order::factory()->create(['status' => 'cancelled']);

    // Оплачено сегодня 50 + 70 = 120; вчера 999 и pending 100 не считаются.
    PaymentInvoice::factory()->create(['status' => 'paid', 'amount_tjs' => '50.00', 'paid_at' => now()]);
    PaymentInvoice::factory()->create(['status' => 'paid', 'amount_tjs' => '70.00', 'paid_at' => now()]);
    PaymentInvoice::factory()->create(['status' => 'paid', 'amount_tjs' => '999.00', 'paid_at' => now()->subDay()]);
    PaymentInvoice::factory()->create(['status' => 'pending', 'amount_tjs' => '100.00']);

    // 4 открытые жалобы + 1 закрытая.
    Report::factory()->count(4)->create();
    Report::factory()->create(['status' => 'resolved']);
});

it('computes dashboard stats correctly', function () {
    Filament::setCurrentPanel(Filament::getPanel('admin'));

    $widget = new StatsOverview;

    // getStats() protected — вызываем напрямую для точной проверки значений.
    $stats = (function (): array {
        return $this->getStats();
    })->call($widget);

    expect($stats[0]->getValue())->toBe('3')      // pending KYC
        ->and($stats[1]->getValue())->toBe('3')   // заказы за сегодня
        ->and($stats[2]->getValue())->toBe('120.00 TJS') // пополнения за сегодня
        ->and($stats[3]->getValue())->toBe('4');  // открытые жалобы
});

it('renders the stats widget on the dashboard', function () {
    Livewire::test(StatsOverview::class)
        ->assertOk()
        ->assertSee('Новые заявки на проверку')
        ->assertSee('Заказы за сегодня')
        ->assertSee('120.00 TJS')
        ->assertSee('Открытые жалобы');

    $this->get('/admin')
        ->assertOk()
        ->assertSee('Последние заявки на проверку');
});

it('lists latest KYC applications in the dashboard table widget', function () {
    $latest = PassportVerification::query()->latest()->first();

    Livewire::test(LatestPassportVerifications::class)
        ->assertOk()
        ->assertCanSeeTableRecords([$latest])
        ->assertSee($latest->user->name);
});

it('counts today by Dushanbe time and matches the JSON desk', function () {
    Order::query()->delete();

    // 20:30 UTC 27-го — в Душанбе уже 01:30 28-го.
    $this->travelTo('2026-12-27 20:30:00');

    Order::factory()->create(['created_at' => '2026-12-27 18:59:00']); // 23:59 27-го
    Order::factory()->create(['created_at' => '2026-12-27 19:01:00']); // 00:01 28-го

    Filament::setCurrentPanel(Filament::getPanel('admin'));
    $stats = (fn (): array => $this->getStats())->call(new StatsOverview);
    expect($stats[1]->getValue())->toBe('1');

    Sanctum::actingAs(User::factory()->admin()->create(), ['panel']);

    $this->getJson('/api/v1/admin/desk')
        ->assertOk()
        ->assertJsonPath('data.stats.ordersToday', 1)
        ->assertJsonPath('data.orders.0.createdOn', '2026-12-28');
});
