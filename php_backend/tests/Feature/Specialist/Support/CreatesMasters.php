<?php

declare(strict_types=1);

namespace Tests\Feature\Specialist\Support;

use App\Modules\Auth\Models\User;
use App\Modules\Specialist\Models\SpecialistProfile;

/**
 * Хелпер тестов Specialist: мастер = activated user + профиль.
 */
final class CreatesMasters
{
    /**
     * @param  array<string, mixed>  $profileAttributes
     * @param  array<string, mixed>  $userAttributes
     */
    public static function make(array $profileAttributes = [], array $userAttributes = []): SpecialistProfile
    {
        $user = User::factory()->specialist()->create($userAttributes);

        return SpecialistProfile::factory()->create(array_merge(
            ['user_id' => $user->id],
            $profileAttributes,
        ));
    }
}
