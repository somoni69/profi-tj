<?php

declare(strict_types=1);

namespace App\Modules\Specialist\Listeners;

use App\Modules\Auth\Events\PublicProfileChanged;
use App\Modules\Specialist\Services\SpecialistApprovalService;

/**
 * Мастер сменил имя или фото: отклонённая анкета снова ждёт проверки.
 */
class RequeueDeclinedProfile
{
    public function __construct(private readonly SpecialistApprovalService $approvals) {}

    public function handle(PublicProfileChanged $event): void
    {
        $this->approvals->requeueDeclined($event->user->id);
    }
}
