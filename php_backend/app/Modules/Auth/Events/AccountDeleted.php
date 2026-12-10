<?php

declare(strict_types=1);

namespace App\Modules\Auth\Events;

use App\Modules\Auth\Models\User;
use Illuminate\Foundation\Events\Dispatchable;
use Illuminate\Queue\SerializesModels;

/**
 * Аккаунт удалён (анонимизирован + softDelete, токены отозваны).
 * Listeners агентов H/D: удаление KYC-фото из private_kyc, обезличивание
 * заказов/отзывов. $user — уже soft-deleted модель.
 */
class AccountDeleted
{
    use Dispatchable;
    use SerializesModels;

    public function __construct(public User $user) {}
}
