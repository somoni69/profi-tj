<?php

declare(strict_types=1);

namespace App\Modules\Verification\Events;

use App\Modules\Verification\Models\PassportVerification;
use Illuminate\Foundation\Events\Dispatchable;

/**
 * KYC-заявка одобрена админом. Specialist модуль выдаёт бейдж
 * «Паспорт проверен» своим слушателем (кросс-модульно — через события).
 */
class VerificationApproved
{
    use Dispatchable;

    public function __construct(public PassportVerification $verification) {}
}
