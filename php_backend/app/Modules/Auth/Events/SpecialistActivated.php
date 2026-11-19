<?php

declare(strict_types=1);

namespace App\Modules\Auth\Events;

use App\Modules\Auth\Models\User;
use Illuminate\Foundation\Events\Dispatchable;
use Illuminate\Queue\SerializesModels;

/**
 * Пользователь впервые активировал роль мастера (is_specialist_activated=true,
 * welcome-бонус начислен). Listener модуля Specialist (агент D) создаёт
 * specialist_profile. Auth профиль НЕ создаёт.
 */
class SpecialistActivated
{
    use Dispatchable;
    use SerializesModels;

    public function __construct(public User $user) {}
}