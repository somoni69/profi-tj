<?php

declare(strict_types=1);

use App\Modules\Catalog\Models\Category;
use App\Modules\Specialist\Models\SpecialistPortfolioItem;
use App\Modules\Specialist\Models\SpecialistService;
use Illuminate\Support\Facades\Storage;
use Laravel\Sanctum\Sanctum;
use Tests\Feature\Specialist\Support\CreatesMasters;

/*
| B-M4 (аудит): DELETE /auth/account обезличивает профиль мастера —
| bio, фото портфолио (public_media), услуги и базовые координаты.
*/

it('anonymizes the specialist profile on account deletion', function () {
    Storage::fake('public_media');

    $profile = CreatesMasters::make([
        'bio' => 'Мастер на все руки, звоните в любое время',
        'base_latitude' => '38.5598000',
        'base_longitude' => '68.7870000',
        'service_radius_km' => 25,
        'is_verified_passport' => true,
        'instagram_username' => 'usto.ali',
        'telegram_username' => 'usto_ali',
        'socials_added_at' => now(),
        'badge_revoked_at' => now(),
        'badge_revoked_reason' => 'Чужой аккаунт',
    ]);

    $category = Category::factory()->create();
    $service = SpecialistService::factory()->create([
        'user_id' => $profile->user_id,
        'category_id' => $category->id,
    ]);

    $item = SpecialistPortfolioItem::factory()->create([
        'user_id' => $profile->user_id,
        's3_key' => 'portfolio/to-anonymize.jpg',
    ]);
    Storage::disk('public_media')->put('portfolio/to-anonymize.jpg', 'fake-image-bytes');

    Sanctum::actingAs($profile->user);

    $this->deleteJson('/api/v1/auth/account')->assertNoContent();

    $fresh = $profile->fresh();

    expect($fresh->bio)->toBeNull()
        ->and($fresh->base_latitude)->toBeNull()
        ->and($fresh->base_longitude)->toBeNull()
        ->and((int) $fresh->service_radius_km)->toBe(0)
        ->and($fresh->is_verified_passport)->toBeFalse()
        ->and($fresh->instagram_username)->toBeNull()
        ->and($fresh->telegram_username)->toBeNull()
        ->and($fresh->socials_added_at)->toBeNull()
        ->and($fresh->badge_revoked_at)->toBeNull()
        ->and($fresh->badge_revoked_reason)->toBeNull()
        ->and($fresh->is_available)->toBeFalse();

    expect(SpecialistService::query()->where('user_id', $profile->user_id)->count())->toBe(0)
        ->and(SpecialistPortfolioItem::query()->where('user_id', $profile->user_id)->count())->toBe(0);

    Storage::disk('public_media')->assertMissing('portfolio/to-anonymize.jpg');

    $this->assertDatabaseMissing('specialist_services', ['id' => $service->id]);
    $this->assertDatabaseMissing('specialist_portfolio', ['id' => $item->id]);
});

it('keeps the profile and services of other masters intact on account deletion', function () {
    Storage::fake('public_media');

    $deleted = CreatesMasters::make(['bio' => 'Удаляемый мастер']);
    $other = CreatesMasters::make(['bio' => 'Другой мастер']);

    $category = Category::factory()->create();
    SpecialistService::factory()->create([
        'user_id' => $other->user_id,
        'category_id' => $category->id,
    ]);

    Sanctum::actingAs($deleted->user);

    $this->deleteJson('/api/v1/auth/account')->assertNoContent();

    expect($other->fresh()->bio)->toBe('Другой мастер')
        ->and(SpecialistService::query()->where('user_id', $other->user_id)->count())->toBe(1);
});
