<?php

declare(strict_types=1);

use App\Filament\Widgets\StatsOverview;
use App\Modules\Auth\Models\User;
use App\Modules\Orders\Models\Order;
use App\Modules\Reviews\Models\Report;
use Filament\Facades\Filament;
use Laravel\Sanctum\Sanctum;
use Livewire\Livewire;

/*
| Дашборд: счётчики заказов и жалоб (оплаты временно отключены).
*/

beforeEach(function () {
    $this->actingAs(User::factory()->admin()->create());

    // Сегодня созданы 3 заказа (отменённый тоже считается) + 1 вчера.
    Order::factory()->count(2)->create(['status' => 'published']);
    Order::factory()->create(['status' => 'published', 'created_at' => now()->subDay()]);
    Order::factory()->create(['status' => 'cancelled']);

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

    expect($stats)->toHaveCount(2)
        ->and($stats[0]->getValue())->toBe('3')   // заказы за сегодня
        ->and($stats[1]->getValue())->toBe('4');  // открытые жалобы
});

it('renders the stats widget on the dashboard', function () {
    Livewire::test(StatsOverview::class)
        ->assertOk()
        ->assertSee('Заказы за сегодня')
        ->assertDontSee('Оплачено за сегодня')
        ->assertSee('Открытые жалобы');

    $this->get('/admin')->assertOk();
});

it('counts today by Dushanbe time and matches the JSON desk', function () {
    Order::query()->delete();

    // 20:30 UTC 27-го — в Душанбе уже 01:30 28-го.
    $this->travelTo('2026-12-27 20:30:00');

    Order::factory()->create(['created_at' => '2026-12-27 18:59:00']); // 23:59 27-го
    Order::factory()->create(['created_at' => '2026-12-27 19:01:00']); // 00:01 28-го

    Filament::setCurrentPanel(Filament::getPanel('admin'));
    $stats = (fn (): array => $this->getStats())->call(new StatsOverview);
    expect($stats[0]->getValue())->toBe('1');

    Sanctum::actingAs(User::factory()->admin()->create(), ['panel']);

    $this->getJson('/api/v1/admin/desk')
        ->assertOk()
        ->assertJsonPath('data.stats.ordersToday', 1)
        ->assertJsonPath('data.orders.0.createdOn', '2026-12-28');
});
