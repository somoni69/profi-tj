<?php

declare(strict_types=1);

namespace App\Modules\Specialist\Listeners;

use App\Modules\Auth\Events\SpecialistActivated;
use App\Modules\Specialist\Models\SpecialistProfile;

/**
 * Auth активировал роль мастера → создаём анкету (идемпотентно).
 */
class CreateSpecialistProfile
{
    public function handle(SpecialistActivated $event): void
    {
        SpecialistProfile::query()->firstOrCreate(
            ['user_id' => $event->user->id],
            ['service_radius_km' => (int) config('profi.geo.default_radius_km')],
        );
    }
}
