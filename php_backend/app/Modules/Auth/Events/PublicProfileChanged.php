<?php

declare(strict_types=1);

namespace App\Modules\Auth\Events;

use App\Modules\Auth\Models\User;
use Illuminate\Foundation\Events\Dispatchable;
use Illuminate\Queue\SerializesModels;

/**
 * Пользователь сменил то, что видят другие: имя или фото. Если значения те
 * же, событие не отправляется.
 */
class PublicProfileChanged
{
    use Dispatchable;
    use SerializesModels;

    public function __construct(public User $user) {}
}
