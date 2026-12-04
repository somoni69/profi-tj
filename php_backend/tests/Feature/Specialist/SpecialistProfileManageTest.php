<?php

declare(strict_types=1);

use App\Modules\Auth\Models\User;
use App\Modules\Catalog\Models\City;
use App\Modules\Specialist\Models\SpecialistProfile;
use Tests\Feature\Specialist\Support\CreatesMasters;

/*
| Своя анкета мастера: GET/PUT /specialist/profile (auth specialist).
*/

it('returns own profile for activated specialist', function () {
    $profile = CreatesMasters::make(['bio' => 'Моя анкета']);

    $this->actingAs($profile->user, 'sanctum')
        ->getJson('/api/v1/specialist/profile')
        ->assertOk()
        ->assertJsonPath('data.id', $profile->user_id)
        ->assertJsonPath('data.bio', 'Моя анкета')
        ->assertJsonPath('data.service_radius_km', 15);
});

it('denies profile access to guests and non-specialists', function () {
    $this->getJson('/api/v1/specialist/profile')->assertStatus(401);

    $client = User::factory()->create();
    $this->actingAs($client, 'sanctum')
        ->getJson('/api/v1/specialist/profile')
        ->assertStatus(403);
});

it('updates profile fields and user city', function () {
    $city = City::factory()->create();
    $profile = CreatesMasters::make();

    $response = $this->actingAs($profile->user, 'sanctum')
        ->putJson('/api/v1/specialist/profile', [
            'bio' => 'Обновлённое описание',
            'experience_years' => 12,
            'base_latitude' => 38.5598,
            'base_longitude' => 68.7870,
            'service_radius_km' => 25,
            'is_available' => false,
            'city_id' => $city->id,
        ]);

    $response->assertOk()
        ->assertJsonPath('data.bio', 'Обновлённое описание')
        ->assertJsonPath('data.experience_years', 12)
        ->assertJsonPath('data.base_latitude', 38.5598)
        ->assertJsonPath('data.base_longitude', 68.787)
        ->assertJsonPath('data.service_radius_km', 25)
        ->assertJsonPath('data.is_available', false)
        ->assertJsonPath('data.city.id', $city->id);

    $profile->refresh();
    expect($profile->bio)->toBe('Обновлённое описание')
        ->and($profile->experience_years)->toBe(12)
        ->and($profile->service_radius_km)->toBe(25)
        ->and($profile->is_available)->toBeFalse()
        ->and($profile->user->city_id)->toBe($city->id);
});

it('preserves coordinates on partial PUT (H12: гео не обнуляется)', function () {
    $profile = CreatesMasters::make();

    $this->actingAs($profile->user, 'sanctum')
        ->putJson('/api/v1/specialist/profile', [
            'base_latitude' => 38.5598,
            'base_longitude' => 68.7870,
        ])->assertOk();

    $this->actingAs($profile->user, 'sanctum')
        ->putJson('/api/v1/specialist/profile', ['bio' => 'Только описание'])
        ->assertOk()
        ->assertJsonPath('data.base_latitude', 38.5598)
        ->assertJsonPath('data.base_longitude', 68.787);
});

it('creates profile on update if activation listener has not run yet', function () {
    $user = User::factory()->specialist()->create();
    expect(SpecialistProfile::query()->whereKey($user->id)->exists())->toBeFalse();

    $this->actingAs($user, 'sanctum')
        ->putJson('/api/v1/specialist/profile', ['bio' => 'Новый мастер'])
        ->assertOk()
        ->assertJsonPath('data.bio', 'Новый мастер');

    expect(SpecialistProfile::query()->whereKey($user->id)->exists())->toBeTrue();
});

it('validates profile update payload', function () {
    $profile = CreatesMasters::make();

    $this->actingAs($profile->user, 'sanctum')
        ->putJson('/api/v1/specialist/profile', [
            'experience_years' => 100,
            'base_latitude' => 95,
            'service_radius_km' => 0,
            'city_id' => 'not-a-uuid',
        ])
        ->assertStatus(422)
        ->assertJsonValidationErrors(['experience_years', 'base_latitude', 'service_radius_km', 'city_id']);
});
