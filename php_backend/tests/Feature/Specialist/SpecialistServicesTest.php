<?php

declare(strict_types=1);

use App\Modules\Auth\Models\User;
use App\Modules\Catalog\Models\Category;
use App\Modules\Specialist\Models\SpecialistService;
use Tests\Feature\Specialist\Support\CreatesMasters;

/*
| Прайс-лист мастера: UNIQUE(user, category), удаление только своего.
*/

it('creates a service', function () {
    $profile = CreatesMasters::make();
    $category = Category::factory()->create();

    $response = $this->actingAs($profile->user, 'sanctum')
        ->postJson('/api/v1/specialist/services', [
            'category_id' => $category->id,
            'price_from_tjs' => '50.00',
            'price_unit' => 'project',
            'comment' => 'Минимальный выезд',
        ]);

    $response->assertCreated()
        ->assertJsonPath('data.category_id', $category->id)
        ->assertJsonPath('data.price_from_tjs', '50.00')
        ->assertJsonPath('data.price_unit', 'project')
        ->assertJsonPath('data.comment', 'Минимальный выезд');

    $this->assertDatabaseHas('specialist_services', [
        'user_id' => $profile->user_id,
        'category_id' => $category->id,
    ]);
});

it('rejects duplicate service for the same category with 422', function () {
    $profile = CreatesMasters::make();
    $category = Category::factory()->create();
    SpecialistService::factory()->create(['user_id' => $profile->user_id, 'category_id' => $category->id]);

    $this->actingAs($profile->user, 'sanctum')
        ->postJson('/api/v1/specialist/services', [
            'category_id' => $category->id,
            'price_from_tjs' => '60.00',
            'price_unit' => 'hour',
        ])
        ->assertStatus(422)
        ->assertJsonValidationErrors(['category_id']);
});

it('allows same category for different masters', function () {
    $category = Category::factory()->create();
    $first = CreatesMasters::make();
    $second = CreatesMasters::make();
    SpecialistService::factory()->create(['user_id' => $first->user_id, 'category_id' => $category->id]);

    $this->actingAs($second->user, 'sanctum')
        ->postJson('/api/v1/specialist/services', [
            'category_id' => $category->id,
            'price_from_tjs' => '60.00',
            'price_unit' => 'm2',
        ])
        ->assertCreated();
});

it('validates service payload', function () {
    $profile = CreatesMasters::make();

    $this->actingAs($profile->user, 'sanctum')
        ->postJson('/api/v1/specialist/services', [
            'category_id' => 'missing',
            'price_from_tjs' => -5,
            'price_unit' => 'day',
        ])
        ->assertStatus(422)
        ->assertJsonValidationErrors(['category_id', 'price_from_tjs', 'price_unit']);
});

it('deletes own service and hides a foreign one as not found', function () {
    $owner = CreatesMasters::make();
    $other = CreatesMasters::make();
    $service = SpecialistService::factory()->create(['user_id' => $owner->user_id]);

    // Чужая услуга — 404, а не 403: 403 подтверждал бы существование (B-L1).
    $this->actingAs($other->user, 'sanctum')
        ->deleteJson('/api/v1/specialist/services/'.$service->id)
        ->assertNotFound();

    $this->actingAs($owner->user, 'sanctum')
        ->deleteJson('/api/v1/specialist/services/'.$service->id)
        ->assertNoContent();

    $this->assertDatabaseMissing('specialist_services', ['id' => $service->id]);
});

it('denies service management to non-specialists', function () {
    $client = User::factory()->create();
    $category = Category::factory()->create();

    $this->actingAs($client, 'sanctum')
        ->postJson('/api/v1/specialist/services', [
            'category_id' => $category->id,
            'price_from_tjs' => '50.00',
            'price_unit' => 'project',
        ])
        ->assertStatus(403);
});
