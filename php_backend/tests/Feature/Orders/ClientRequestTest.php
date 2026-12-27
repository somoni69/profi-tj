<?php

declare(strict_types=1);

use App\Modules\Auth\Models\User;
use App\Modules\Catalog\Models\Category;
use App\Modules\Catalog\Models\City;
use App\Modules\Orders\Models\ClientRequest;
use App\Support\Admin\AdminAction;
use Laravel\Sanctum\Sanctum;

/*
| POST /requests (public): заявка заказчика с сайта; разбор — в панели.
*/

function clientRequestPayload(array $overrides = []): array
{
    return array_merge([
        'phone' => '+992901234567',
        'city_slug' => 'dushanbe',
        'category_slug' => 'santekhniki',
        'description' => 'Течёт кран на кухне, 103 мкр',
    ], $overrides);
}

beforeEach(function (): void {
    City::factory()->create(['slug' => 'dushanbe']);
    Category::factory()->create(['slug' => 'santekhniki', 'name_ru' => 'Сантехники']);
});

it('stores a client request from a guest', function (): void {
    $response = $this->postJson('/api/v1/requests', clientRequestPayload())
        ->assertCreated()
        ->assertJsonPath('data.status', 'new');

    expect($response->json('data.id'))->toBeUuidV7();

    $this->assertDatabaseHas('client_requests', clientRequestPayload(['status' => 'new']));
});

it('does not duplicate the same request', function (): void {
    $first = $this->postJson('/api/v1/requests', clientRequestPayload())->assertCreated();
    $second = $this->postJson('/api/v1/requests', clientRequestPayload())->assertCreated();

    expect($second->json('data.id'))->toBe($first->json('data.id'))
        ->and(ClientRequest::query()->count())->toBe(1);
});

it('validates the phone, the slugs and the description', function (): void {
    $this->postJson('/api/v1/requests', [])
        ->assertStatus(422)
        ->assertJsonValidationErrors(['phone', 'city_slug', 'category_slug', 'description']);

    $this->postJson('/api/v1/requests', clientRequestPayload([
        'phone' => '901234567',
        'city_slug' => 'moscow',
        'category_slug' => 'unknown',
        'description' => 'кран',
    ]))
        ->assertStatus(422)
        ->assertJsonValidationErrors(['phone', 'city_slug', 'category_slug', 'description']);

    expect(ClientRequest::query()->count())->toBe(0);
});

it('limits requests per phone but not different clients behind one ip', function (): void {
    for ($i = 0; $i < 6; $i++) {
        $this->postJson('/api/v1/requests', clientRequestPayload(['phone' => '+99290123450'.$i]))
            ->assertCreated();
    }

    for ($i = 0; $i < 5; $i++) {
        $this->postJson('/api/v1/requests', clientRequestPayload(['description' => 'Заявка номер '.$i]))
            ->assertCreated();
    }

    $this->postJson('/api/v1/requests', clientRequestPayload(['description' => 'Шестая заявка']))
        ->assertStatus(429)
        ->assertHeader('Retry-After');
});

it('shows new requests first to an admin and lets them mark one as contacted', function (): void {
    ClientRequest::factory()->create(['status' => 'contacted']);
    $fresh = ClientRequest::factory()->create(['created_at' => now()->subDay()]);

    Sanctum::actingAs(User::factory()->admin()->create(), ['panel']);

    $desk = $this->getJson('/api/v1/admin/desk')->assertOk();

    expect($desk->json('data.requests.0.id'))->toBe($fresh->id)
        ->and($desk->json('data.requests.0.phone'))->toBe($fresh->phone)
        ->and($desk->json('data.requests.0.category'))->toBe('Сантехники')
        ->and($desk->json('data.totals.requests'))->toBe(2);

    $this->postJson("/api/v1/admin/requests/{$fresh->id}/contacted")->assertOk();
    expect($fresh->fresh()->status)->toBe('contacted')
        ->and(AdminAction::query()->where('action', 'request.contacted')->where('target_id', $fresh->id)->count())->toBe(1);

    $this->postJson("/api/v1/admin/requests/{$fresh->id}/contacted")->assertStatus(422);
});

it('hides client requests from a moderator', function (): void {
    $clientRequest = ClientRequest::factory()->create();

    Sanctum::actingAs(User::factory()->create(['role' => 'moderator']), ['panel']);

    $desk = $this->getJson('/api/v1/admin/desk')->assertOk();
    expect($desk->json('data.requests'))->toBe([])
        ->and($desk->getContent())->not->toContain($clientRequest->phone);

    $this->postJson("/api/v1/admin/requests/{$clientRequest->id}/contacted")->assertForbidden();
});
