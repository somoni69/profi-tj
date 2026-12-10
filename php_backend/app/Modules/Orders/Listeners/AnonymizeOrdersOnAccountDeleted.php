<?php

declare(strict_types=1);

namespace App\Modules\Orders\Listeners;

use App\Modules\Auth\Events\AccountDeleted;
use App\Modules\Orders\Models\Order;
use App\Modules\Orders\Models\OrderAttachment;
use App\Support\Geo\GeoSchema;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Storage;

/**
 * Обезличивание заказов удалённого клиента (api-contract.md:16):
 * адрес и координаты обнуляются, фото заказа удаляются из public_media.
 * Title/description остаются — клиент уже анонимизирован на уровне users.
 */
class AnonymizeOrdersOnAccountDeleted
{
    public function handle(AccountDeleted $event): void
    {
        $userId = $event->user->id;

        $orderIds = Order::query()->where('client_id', $userId)->select('id');

        $keys = OrderAttachment::query()->whereIn('order_id', $orderIds)->pluck('s3_key')->all();

        if ($keys !== []) {
            Storage::disk('public_media')->delete($keys);
        }

        OrderAttachment::query()->whereIn('order_id', $orderIds)->delete();

        Order::query()->where('client_id', $userId)->update([
            'address_text' => null,
            'location_latitude' => null,
            'location_longitude' => null,
        ]);

        // PostGIS-точка лежит отдельной колонкой: без её очистки дом клиента
        // остаётся в БД и продолжает матчиться в ленте мастерам.
        if (GeoSchema::isPostgres()) {
            DB::table('orders')->where('client_id', $userId)->update(['location' => null]);
        }
    }
}
