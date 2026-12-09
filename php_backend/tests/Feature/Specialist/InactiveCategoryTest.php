<?php

declare(strict_types=1);

use App\Modules\Catalog\Contracts\CatalogReader;
use App\Modules\Catalog\Models\Category;
use App\Modules\Specialist\Models\SpecialistService;
use Tests\Feature\Specialist\Support\CreatesMasters;

/*
| M3: отключённая админом категория должна отклоняться везде.
| Раньше мастер мог добавить услугу в деактивированную категорию и продолжал
| попадать в GET /specialists?category_id=..., хотя StoreOrderRequest уже
| проверял is_active.
*/

it('rejects a new service in a deactivated category', function (): void {
    $profile = CreatesMasters::make();
    $category = Category::factory()->create(['is_active' => false]);

    $this->actingAs($profile->user, 'sanctum')
        ->postJson('/api/v1/specialist/services', [
            'category_id' => $category->id,
            'price_from_tjs' => '50.00',
            'price_unit' => 'project',
        ])
        ->assertStatus(422)
        ->assertJsonValidationErrors(['category_id']);

    expect(SpecialistService::query()->count())->toBe(0);
});

it('hides masters from the list of a deactivated category', function (): void {
    $root = Category::factory()->create();
    $leaf = Category::factory()->create(['parent_id' => $root->id, 'is_active' => false]);

    $master = CreatesMasters::make();
    SpecialistService::factory()->create(['user_id' => $master->user_id, 'category_id' => $leaf->id]);

    $this->getJson('/api/v1/specialists?category_id='.$leaf->id)
        ->assertOk()
        ->assertJsonCount(0, 'data');

    // По корню деактивированный ребёнок тоже не подтягивается.
    $this->getJson('/api/v1/specialists?category_id='.$root->id)
        ->assertOk()
        ->assertJsonCount(0, 'data');
});

it('keeps masters visible in a still active sibling category', function (): void {
    $root = Category::factory()->create();
    $active = Category::factory()->create(['parent_id' => $root->id, 'is_active' => true]);
    $inactive = Category::factory()->create(['parent_id' => $root->id, 'is_active' => false]);

    $master = CreatesMasters::make();
    SpecialistService::factory()->create(['user_id' => $master->user_id, 'category_id' => $active->id]);

    $this->getJson('/api/v1/specialists?category_id='.$root->id)
        ->assertOk()
        ->assertJsonCount(1, 'data')
        ->assertJsonPath('data.0.id', $master->user_id);

    $this->getJson('/api/v1/specialists?category_id='.$inactive->id)
        ->assertOk()
        ->assertJsonCount(0, 'data');
});

it('drops deactivated categories from withRelatives', function (): void {
    $root = Category::factory()->create();
    $active = Category::factory()->create(['parent_id' => $root->id]);
    $inactive = Category::factory()->create(['parent_id' => $root->id, 'is_active' => false]);
    $disabledRoot = Category::factory()->create(['is_active' => false]);

    $catalog = app(CatalogReader::class);

    expect($catalog->withRelatives([$active->id]))->toContain($root->id, $active->id)
        ->and($catalog->withRelatives([$active->id]))->not->toContain($inactive->id)
        ->and($catalog->withRelatives([$inactive->id]))->toBe([])
        ->and($catalog->withRelatives([$disabledRoot->id]))->toBe([]);
});
