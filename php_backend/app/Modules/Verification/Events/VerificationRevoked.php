<?php

declare(strict_types=1);

namespace App\Modules\Verification\Events;

use App\Modules\Verification\Models\PassportVerification;
use Illuminate\Foundation\Events\Dispatchable;

/**
 * Бейдж «Паспорт проверен» отозван админом (аудит M16/L7).
 * Specialist модуль снимает бейдж своим слушателем.
 */
class VerificationRevoked
{
    use Dispatchable;

    public function __construct(public PassportVerification $verification) {}
}
