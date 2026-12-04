<?php

declare(strict_types=1);

use App\Modules\Auth\Models\User;
use App\Modules\Catalog\Models\Category;
use App\Modules\Specialist\Models\SpecialistPortfolioItem;
use App\Modules\Specialist\Models\SpecialistService;
use Illuminate\Support\Facades\Storage;
use Tests\Feature\Specialist\Support\CreatesMasters;

/*
| B-L1: 403 как оракул существования. «Не владелец» → 404 (объект как будто
| не существует), «нет прав по роли» → 403 остаётся.
*/

it('hides a foreign service as not found and keeps it intact', function () {
    $owner = CreatesMasters::make();
    $other = CreatesMasters::make();

    $service = SpecialistService::factory()->create(['user_id' => $owner->user_id]);

    $this->actingAs($other->user, 'sanctum')
        ->deleteJson('/api/v1/specialist/services/'.$service->id)
        ->assertNotFound();

    // Чужая услуга не тронута.
    $this->assertDatabaseHas('specialist_services', ['id' => $service->id]);
});

it('hides a foreign portfolio photo as not found and keeps file and row', function () {
    Storage::fake('public_media');

    $owner = CreatesMasters::make();
    $other = CreatesMasters::make();

    $item = SpecialistPortfolioItem::factory()->create([
        'user_id' => $owner->user_id,
        's3_key' => 'portfolio/foreign.jpg',
    ]);
    Storage::disk('public_media')->put('portfolio/foreign.jpg', 'fake-image-bytes');

    $this->actingAs($other->user, 'sanctum')
        ->deleteJson('/api/v1/specialist/portfolio/'.$item->id)
        ->assertNotFound();

    $this->assertDatabaseHas('specialist_portfolio', ['id' => $item->id]);
    Storage::disk('public_media')->assertExists('portfolio/foreign.jpg');
});

it('keeps 403 for a role-based refusal and 404 for a foreign object', function () {
    // Не активированный мастер → 403 (права по роли, объект тут ни при чём).
    $client = User::factory()->create();
    $category = Category::factory()->create();

    $this->actingAs($client, 'sanctum')
        ->postJson('/api/v1/specialist/services', [
            'category_id' => $category->id,
            'price_from_tjs' => '50.00',
            'price_unit' => 'project',
        ])
        ->assertStatus(403);

    // Не-UUID в пути → 404, как и раньше (находка B-M1).
    $this->actingAs($client, 'sanctum')
        ->deleteJson('/api/v1/specialist/services/not-a-uuid')
        ->assertNotFound();
});
