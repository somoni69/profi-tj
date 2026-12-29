<?php

declare(strict_types=1);

use App\Modules\Auth\Models\User;
use App\Modules\Billing\Models\Purchase;
use App\Modules\Catalog\Models\City;
use App\Modules\Orders\Models\ClientRequest;
use App\Modules\Orders\Models\Order;
use App\Modules\Reviews\Models\Report;
use App\Modules\Specialist\Models\MasterLead;
use Laravel\Sanctum\Sanctum;
use Tests\Feature\Specialist\Support\CreatesMasters;

/*
| Поиск по всей базе (деск показывает только последние 50 строк).
*/

it('finds an old user that the desk no longer shows', function (): void {
    $old = User::factory()->create([
        'name' => 'Далер Старый',
        'phone' => '+992901234567',
        'created_at' => now()->subYear(),
    ]);
    User::factory()->count(51)->create();

    Sanctum::actingAs(User::factory()->admin()->create(), ['panel']);

    expect(collect($this->getJson('/api/v1/admin/desk')->json('data.users'))->pluck('id'))->not->toContain($old->id);

    $this->getJson('/api/v1/admin/users?q='.urlencode('Далер'))
        ->assertOk()
        ->assertJsonPath('data.0.id', $old->id)
        ->assertJsonPath('meta.total', 1);

    // Номер вводят с пробелами, в базе он слитный.
    $this->getJson('/api/v1/admin/users?q='.urlencode('+992 90 123 45 67'))
        ->assertOk()
        ->assertJsonPath('data.0.id', $old->id);
});

it('pages through all users', function (): void {
    Sanctum::actingAs(User::factory()->admin()->create(), ['panel']);
    User::factory()->count(54)->create();

    $this->getJson('/api/v1/admin/users?page=2')
        ->assertOk()
        ->assertJsonCount(5, 'data')
        ->assertJsonPath('meta.current_page', 2)
        ->assertJsonPath('meta.last_page', 2)
        ->assertJsonPath('meta.total', 55);
});

it('treats like wildcards as plain text', function (): void {
    Sanctum::actingAs(User::factory()->admin()->create(['name' => 'Админ']), ['panel']);

    $this->getJson('/api/v1/admin/users?q='.urlencode('%'))
        ->assertOk()
        ->assertJsonPath('meta.total', 0);
});

it('lets a moderator search orders but never by phone', function (): void {
    $client = User::factory()->create(['name' => 'Клиент', 'phone' => '+992907654321']);
    $order = Order::factory()->create(['client_id' => $client->id, 'title' => 'Починить кран']);

    Sanctum::actingAs(User::factory()->create(['role' => 'moderator']), ['panel']);

    $found = $this->getJson('/api/v1/admin/orders?q='.urlencode('кран'))->assertOk();
    expect($found->json('data.0.id'))->toBe($order->id)
        ->and($found->getContent())->not->toContain('+992907654321');

    $this->getJson('/api/v1/admin/orders?q=907654321')->assertOk()->assertJsonPath('meta.total', 0);
    $this->getJson('/api/v1/admin/users?q=907654321')->assertForbidden();

    Sanctum::actingAs(User::factory()->admin()->create(), ['panel']);

    $this->getJson('/api/v1/admin/orders?q=907654321')->assertOk()->assertJsonPath('data.0.id', $order->id);
});

it('finds an old row of every section by what the operator knows', function (string $section, string $term, Closure $make): void {
    $id = $make();

    Sanctum::actingAs(User::factory()->admin()->create(['name' => 'Админ']), ['panel']);

    $this->getJson("/api/v1/admin/{$section}?q=".urlencode($term))
        ->assertOk()
        ->assertJsonPath('meta.total', 1)
        ->assertJsonPath('data.0.id', $id);

    $this->getJson("/api/v1/admin/{$section}?q=".urlencode('нет такого'))
        ->assertOk()
        ->assertJsonPath('meta.total', 0);
})->with([
    'проверка по телефону' => ['verifications', '90 765 43 21', function (): string {
        CreatesMasters::make(['telegram_username' => 'other_master']);

        return CreatesMasters::make(['telegram_username' => 'usto_ali'], ['phone' => '+992907654321'])->user_id;
    }],
    'проверка по Instagram' => ['verifications', '@Santehnik.TJ', function (): string {
        CreatesMasters::make(['instagram_username' => 'elektrik.tj']);

        return CreatesMasters::make(['instagram_username' => 'santehnik.tj'])->user_id;
    }],
    'лид по городу' => ['leads', 'Худжанд', function (): string {
        City::factory()->create(['slug' => 'khujand', 'name_ru' => 'Худжанд']);
        MasterLead::factory()->create(['city_slug' => 'dushanbe']);

        return MasterLead::factory()->create(['city_slug' => 'khujand'])->id;
    }],
    'заявка по описанию' => ['requests', 'бойлер', function (): string {
        ClientRequest::factory()->create(['description' => 'Повесить люстру']);

        return ClientRequest::factory()->create(['description' => 'Не греет бойлер'])->id;
    }],
    'оплата по комментарию' => ['purchases', '4821', function (): string {
        Purchase::factory()->create();

        return Purchase::factory()->create(['comment' => 'Карта на 4821'])->id;
    }],
    'мастер по имени' => ['masters', 'Далер', function (): string {
        CreatesMasters::make();

        return CreatesMasters::make([], ['name' => 'Далер Усто'])->user_id;
    }],
    'жалоба по названию заказа' => ['reports', 'Подозрительный', function (): string {
        $make = fn (string $title): string => Report::factory()->create([
            'reportable_type' => 'order',
            'reportable_id' => Order::factory()->create(['title' => $title])->id,
            'comment' => null,
        ])->id;
        $make('Обычный заказ');

        return $make('Подозрительный заказ');
    }],
]);

it('continues the desk on the second page, waiting rows first', function (): void {
    MasterLead::factory()->count(50)->create(['status' => 'contacted']);
    $waiting = MasterLead::factory()->create(['status' => 'new', 'created_at' => now()->subYear()]);

    Sanctum::actingAs(User::factory()->admin()->create(), ['panel']);

    $desk = $this->getJson('/api/v1/admin/desk')->json('data.leads');
    $first = $this->getJson('/api/v1/admin/leads')->json('data');
    $second = $this->getJson('/api/v1/admin/leads?page=2')->json('data');

    expect($first[0]['id'])->toBe($waiting->id)
        ->and(array_column($first, 'id'))->toBe(array_column($desk, 'id'))
        ->and($second)->toHaveCount(1)
        ->and(array_column($first, 'id'))->not->toContain($second[0]['id']);
});

it('opens only complaints to a moderator', function (string $section): void {
    Sanctum::actingAs(User::factory()->create(['role' => 'moderator']), ['panel']);

    $this->getJson('/api/v1/admin/reports')->assertOk();
    $this->getJson("/api/v1/admin/{$section}")->assertForbidden();
})->with(['verifications', 'leads', 'requests', 'purchases']);

it('finds exactly one row by its full id', function (string $section, Closure $make): void {
    $make();
    $wanted = $make();

    Sanctum::actingAs(User::factory()->admin()->create(), ['panel']);

    $this->getJson("/api/v1/admin/{$section}?q={$wanted}")
        ->assertOk()
        ->assertJsonCount(1, 'data')
        ->assertJsonPath('data.0.id', $wanted);
})->with([
    'пользователь' => ['users', fn (): string => User::factory()->create()->id],
    'заказ' => ['orders', fn (): string => Order::factory()->create()->id],
    'мастер' => ['masters', fn (): string => CreatesMasters::make()->user_id],
]);
