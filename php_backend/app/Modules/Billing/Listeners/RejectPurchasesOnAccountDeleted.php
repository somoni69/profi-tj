<?php

declare(strict_types=1);

namespace App\Modules\Billing\Listeners;

use App\Enums\PurchaseStatus;
use App\Modules\Auth\Events\AccountDeleted;
use App\Modules\Billing\Models\Purchase;

/**
 * Аккаунт удалён: открытые заявки закрываются, личный комментарий стирается.
 */
class RejectPurchasesOnAccountDeleted
{
    public function handle(AccountDeleted $event): void
    {
        Purchase::query()
            ->where('user_id', $event->user->id)
            ->where('status', PurchaseStatus::Pending)
            ->update(['status' => PurchaseStatus::Rejected, 'reject_reason' => 'Аккаунт удалён.', 'decided_at' => now()]);

        Purchase::query()->where('user_id', $event->user->id)->update(['comment' => null]);
    }
}
