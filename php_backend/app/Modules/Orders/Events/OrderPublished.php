<?php

declare(strict_types=1);

namespace App\Modules\Orders\Events;

use App\Modules\Orders\Models\Order;
use Illuminate\Foundation\Events\Dispatchable;
use Illuminate\Queue\SerializesModels;

/**
 * Заказ опубликован. Listener модуля Orders ставит MatchSpecialistsJob
 * (гео-матчинг мастеров → push).
 */
class OrderPublished
{
    use Dispatchable;
    use SerializesModels;

    public function __construct(public Order $order) {}
}
