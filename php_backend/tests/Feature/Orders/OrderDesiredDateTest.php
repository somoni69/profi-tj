<?php

declare(strict_types=1);

use App\Modules\Auth\Models\User;
use App\Modules\Catalog\Models\Category;
use App\Modules\Catalog\Models\City;
use App\Modules\Orders\Models\Order;
use Illuminate\Support\Facades\Queue;

/*
| Желаемая дата в прошлом — ошибка ввода. «Вчера» допускается: сервер живёт
| в UTC, а у клиента может быть уже следующий день.
*/

beforeEach(function (): void {
    Queue::fake();
    $this->travelTo(now()->setTime(12, 0));

    $payload = [
        'category_id' => Category::factory()->create()->id,
        'city_id' => City::factory()->create()->id,
        'title' => 'Починить кран',
        'description' => 'Течёт',
        'urgency' => 'flexible',
    ];
    $client = User::factory()->create();

    $this->submit = fn (string $date) => $this->actingAs($client, 'sanctum')
        ->postJson('/api/v1/orders', [...$payload, 'desired_date' => $date]);
});

it('rejects a desired date in the past', function (int $daysAgo): void {
    ($this->submit)(now()->subDays($daysAgo)->toIso8601String())
        ->assertStatus(422)
        ->assertJsonPath('errors.desired_date.0', 'Желаемая дата уже прошла. Укажите сегодняшний день или позже.');

    expect(Order::query()->count())->toBe(0);
})->with([2, 400]);

it('accepts yesterday, today and later', function (int $daysAhead): void {
    ($this->submit)(now()->addDays($daysAhead)->toIso8601String())->assertCreated();
})->with([-1, 0, 30]);

it('reports a malformed date once', function (): void {
    ($this->submit)('не дата')
        ->assertStatus(422)
        ->assertJsonCount(1, 'errors.desired_date');
});
