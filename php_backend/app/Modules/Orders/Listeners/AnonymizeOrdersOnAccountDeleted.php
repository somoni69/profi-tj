<?php

declare(strict_types=1);

namespace App\Modules\Orders\Listeners;

use App\Enums\OrderStatus;
use App\Modules\Auth\Events\AccountDeleted;
use App\Modules\Orders\Models\Order;
use App\Modules\Orders\Models\OrderAttachment;
use App\Modules\Orders\Models\OrderBid;
use App\Modules\Orders\Services\IdempotencyStore;
use App\Modules\Orders\Services\OrderService;
use App\Support\Geo\GeoSchema;
use App\Support\Media\StoredFiles;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\ValidationException;

/**
 * Обезличивание заказов удалённого клиента (api-contract.md:16):
 * адрес и координаты обнуляются, фото заказа удаляются из public_media.
 * Title/description остаются — клиент уже анонимизирован на уровне users.
 *
 * Живые заказы (published, in_progress) отменяются тем же путём, что и
 * админская отмена: они уходят из ленты, а отклики без открытых контактов
 * возвращаются через ledger. Завершённые и уже отменённые не трогаем.
 * Текст отклика удалённого мастера заменяется заглушкой: в нём мог быть номер,
 * а слушатель чата это поле не видит.
 * Сохранённые ответы Idempotency-Key с его телефоном и адресом стираются.
 */
class AnonymizeOrdersOnAccountDeleted
{
    /**
     * Та же заглушка, что у тела чата: колонка message NOT NULL.
     */
    private const REDACTED_BID_MESSAGE = '[сообщение удалено]';

    public function __construct(
        private readonly OrderService $orders,
        private readonly IdempotencyStore $idempotency,
    ) {}

    public function handle(AccountDeleted $event): void
    {
        $userId = $event->user->id;

        $orderIds = Order::query()->where('client_id', $userId)->select('id');

        $keys = OrderAttachment::query()->whereIn('order_id', $orderIds)->pluck('s3_key')->all();

        StoredFiles::delete('public_media', $keys);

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

        Order::query()
            ->where('client_id', $userId)
            ->whereIn('status', [OrderStatus::Published, OrderStatus::InProgress])
            ->orderBy('id')
            ->each(function (Order $order): void {
                try {
                    $this->orders->cancelByAdmin($order);
                } catch (ValidationException) {
                    // Между выборкой и блокировкой заказ уже вышел из published/in_progress.
                }
            });

        OrderBid::query()
            ->where('specialist_id', $userId)
            ->where('message', '!=', self::REDACTED_BID_MESSAGE)
            ->update(['message' => self::REDACTED_BID_MESSAGE]);

        $this->idempotency->forgetDeletedAccount($userId);
    }
}
