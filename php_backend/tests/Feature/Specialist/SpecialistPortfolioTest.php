<?php

declare(strict_types=1);

use App\Modules\Specialist\Models\SpecialistPortfolioItem;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Storage;
use Tests\Feature\Specialist\Support\CreatesMasters;

/*
| Портфолио мастера: multipart photos[] до 10, jpeg/png/webp ≤5MB, public_media.
*/

beforeEach(function () {
    Storage::fake('public_media');
});

it('uploads portfolio photos to public_media', function () {
    $profile = CreatesMasters::make();

    $response = $this->actingAs($profile->user, 'sanctum')
        ->post('/api/v1/specialist/portfolio', [
            'photos' => [
                UploadedFile::fake()->image('work1.jpg', 800, 600),
                UploadedFile::fake()->image('work2.png', 800, 600),
            ],
        ], ['Accept' => 'application/json']);

    $response->assertCreated()->assertJsonCount(2, 'data');

    $items = SpecialistPortfolioItem::query()->where('user_id', $profile->user_id)->orderBy('sort_order')->get();
    expect($items)->toHaveCount(2);

    foreach ($items as $index => $item) {
        Storage::disk('public_media')->assertExists($item->s3_key);
        expect($item->sort_order)->toBe($index)
            ->and($response->json("data.{$index}.id"))->toBe($item->id)
            ->and($response->json("data.{$index}.url"))->toBe(Storage::disk('public_media')->url($item->s3_key));
    }
});

it('rejects more than 10 photos per upload', function () {
    $profile = CreatesMasters::make();
    $photos = [];
    for ($i = 0; $i < 11; $i++) {
        $photos[] = UploadedFile::fake()->image("work{$i}.jpg");
    }

    $this->actingAs($profile->user, 'sanctum')
        ->post('/api/v1/specialist/portfolio', ['photos' => $photos], ['Accept' => 'application/json'])
        ->assertStatus(422)
        ->assertJsonValidationErrors(['photos']);
});

it('rejects when total portfolio would exceed 10 items', function () {
    $profile = CreatesMasters::make();
    SpecialistPortfolioItem::factory()->count(9)->create(['user_id' => $profile->user_id]);

    $this->actingAs($profile->user, 'sanctum')
        ->post('/api/v1/specialist/portfolio', [
            'photos' => [
                UploadedFile::fake()->image('a.jpg'),
                UploadedFile::fake()->image('b.jpg'),
            ],
        ], ['Accept' => 'application/json'])
        ->assertStatus(422)
        ->assertJsonValidationErrors(['photos']);
});

it('rejects unsupported mime types', function () {
    $profile = CreatesMasters::make();

    $this->actingAs($profile->user, 'sanctum')
        ->post('/api/v1/specialist/portfolio', [
            'photos' => [UploadedFile::fake()->create('doc.gif', 100, 'image/gif')],
        ], ['Accept' => 'application/json'])
        ->assertStatus(422)
        ->assertJsonValidationErrors(['photos.0']);
});

it('deletes own portfolio item with file and hides a foreign one as not found', function () {
    $owner = CreatesMasters::make();
    $other = CreatesMasters::make();

    $item = SpecialistPortfolioItem::factory()->create([
        'user_id' => $owner->user_id,
        's3_key' => 'portfolio/to-delete.jpg',
    ]);
    Storage::disk('public_media')->put('portfolio/to-delete.jpg', 'fake-image-bytes');

    // Чужое фото — 404, а не 403: 403 подтверждал бы существование (B-L1).
    $this->actingAs($other->user, 'sanctum')
        ->deleteJson('/api/v1/specialist/portfolio/'.$item->id)
        ->assertNotFound();

    $this->actingAs($owner->user, 'sanctum')
        ->deleteJson('/api/v1/specialist/portfolio/'.$item->id)
        ->assertNoContent();

    $this->assertDatabaseMissing('specialist_portfolio', ['id' => $item->id]);
    Storage::disk('public_media')->assertMissing('portfolio/to-delete.jpg');
});
