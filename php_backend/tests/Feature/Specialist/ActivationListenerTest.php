<?php

declare(strict_types=1);

use App\Modules\Auth\Events\SpecialistActivated;
use App\Modules\Auth\Models\User;
use App\Modules\Specialist\Models\SpecialistProfile;

/*
| Listener CreateSpecialistProfile: Auth dispatch SpecialistActivated →
| анкета мастера создаётся идемпотентно.
*/

it('creates specialist profile on SpecialistActivated event', function () {
    $user = User::factory()->specialist()->create();

    expect(SpecialistProfile::query()->whereKey($user->id)->exists())->toBeFalse();

    event(new SpecialistActivated($user));

    $profile = SpecialistProfile::query()->whereKey($user->id)->first();
    expect($profile)->not->toBeNull()
        ->and($profile->service_radius_km)->toBe((int) config('profi.geo.default_radius_km'))
        ->and($profile->is_available)->toBeTrue();
});

it('is idempotent and keeps existing profile untouched', function () {
    $user = User::factory()->specialist()->create();
    SpecialistProfile::query()->create([
        'user_id' => $user->id,
        'bio' => 'Уже заполнено',
        'service_radius_km' => 30,
    ]);

    event(new SpecialistActivated($user));
    event(new SpecialistActivated($user));

    expect(SpecialistProfile::query()->whereKey($user->id)->count())->toBe(1);

    $profile = SpecialistProfile::query()->whereKey($user->id)->first();
    expect($profile->bio)->toBe('Уже заполнено')
        ->and($profile->service_radius_km)->toBe(30);
});
