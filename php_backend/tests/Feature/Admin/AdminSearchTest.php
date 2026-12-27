<?php

declare(strict_types=1);

use App\Modules\Auth\Models\User;
use App\Modules\Orders\Models\Order;
use App\Modules\Verification\Models\PassportVerification;
use Illuminate\Support\Facades\Storage;
use Laravel\Sanctum\Sanctum;

/*
| Поиск по всей базе (деск показывает только последние 50 строк)
| и фото паспорта в JSON-панели.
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

it('gives passport photo links to an admin only', function (): void {
    Storage::fake('private_kyc');
    $verification = PassportVerification::factory()->create();

    Sanctum::actingAs(User::factory()->create(['role' => 'moderator']), ['panel']);
    $this->getJson("/api/v1/admin/verifications/{$verification->id}/photos")->assertForbidden();

    Sanctum::actingAs(User::factory()->admin()->create(), ['panel']);
    $response = $this->getJson("/api/v1/admin/verifications/{$verification->id}/photos")->assertOk();

    expect($response->json('data.front'))->toBeString()
        ->and($response->json('data.selfie'))->toBeString()
        ->and($response->headers->get('Cache-Control'))->toContain('no-store');
});
