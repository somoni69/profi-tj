<?php

declare(strict_types=1);

namespace App\Modules\Specialist\Listeners;

use App\Modules\Specialist\Models\SpecialistProfile;
use App\Modules\Verification\Events\VerificationApproved;
use App\Modules\Verification\Events\VerificationRevoked;

/**
 * Бейдж «Паспорт проверен» — данные модуля Specialist; решение принимает
 * админка через модуль Verification. Кросс-модульная связь — события (L7).
 */
class UpdateBadgeOnVerification
{
    public function handle(VerificationApproved|VerificationRevoked $event): void
    {
        SpecialistProfile::query()->updateOrCreate(
            ['user_id' => $event->verification->user_id],
            ['is_verified_passport' => $event instanceof VerificationApproved],
        );
    }
}
