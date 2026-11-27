<?php

declare(strict_types=1);

namespace App\Modules\Orders\Services;

use App\Enums\BidStatus;
use App\Enums\OrderStatus;
use App\Modules\Auth\Models\User;
use App\Modules\Billing\Contracts\WalletServiceInterface;
use App\Modules\Chat\Contracts\ChatServiceInterface;
use App\Modules\Orders\Events\OrderPublished;
use App\Modules\Orders\Jobs\SendPushJob;
use App\Modules\Orders\Models\Order;
use App\Modules\Orders\Models\OrderAttachment;
use App\Modules\Orders\Models\OrderBid;
use App\Modules\Specialist\Models\SpecialistProfile;
use App\Modules\Specialist\Services\GeoMatching;
use Illuminate\Auth\Access\AuthorizationException;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\ValidationException;

/**
 * Бизнес-ядро заказов: публикация, платные отклики, выбор мастера,
 * открытие контактов, завершение и отмена со статусными переходами.
 *
 * Деньги — только через WalletServiceInterface (ledger модуля Billing);
 * чат — через ChatServiceInterface; push — через SendPushJob.
 * InsufficientBalanceException (402) пробрасывается наверх (renderable).
 */
class OrderService
{
    public function __construct(
        private readonly WalletServiceInterface $wallet,
        private readonly ChatServiceInterface $chat,
        private readonly GeoMatching $geo,
    ) {}

    /**
     * Создать заказ (published) + фото в public_media + событие OrderPublished.
     *
     * @param array<string, mixed> $attributes
     * @param array<int, UploadedFile> $photos
     */
    public function create(User $client, array $attributes, array $photos = []): Order
    {
        $order = DB::transaction(function () use ($client, $attributes, $photos): Order {
            $order = Order::query()->create([
                'client_id' => $client->id,
                'category_id' => $attributes['category_id'],
                'city_id' => $attributes['city_id'],
                'district_id' => $attributes['district_id'] ?? null,
                'title' => $attributes['title'],
                'description' => $attributes['description'],
                'budget_tjs' => $attributes['budget_tjs'] ?? null,
                'address_text' => $attributes['address_text'] ?? null,
                'location_latitude' => $attributes['latitude'] ?? null,
                'location_longitude' => $attributes['longitude'] ?? null,
                'desired_date' => $attributes['desired_date'] ?? null,
                'urgency' => $attributes['urgency'],
                'status' => OrderStatus::Published,
            ]);

            foreach ($photos as $index => $photo) {
                OrderAttachment::query()->create([
                    'order_id' => $order->id,
                    's3_key' => $photo->store("orders/{$order->id}", 'public_media'),
                    'sort_order' => $index,
                ]);
            }

            $this->geo->syncGeographyPoint(
                $order,
                'location',
                $order->location_latitude !== null ? (float) $order->location_latitude : null,
                $order->location_longitude !== null ? (float) $order->location_longitude : null,
            );

            return $order;
        });

        // После коммита: job матчинга увидит заказ в БД.
        event(new OrderPublished($order));

        return $order;
    }

    /**
     * Платный отклик мастера. Списывает lead_price через WalletService,
     * создаёт OrderBid, открывает чат, пуш клиенту.
     *
     * @param array<string, mixed> $attributes
     */
    public function placeBid(User $specialist, Order $order, array $attributes): OrderBid
    {
        abort_unless($specialist->is_specialist_activated, 403, 'Отклики доступны только активированному мастеру.');

        $this->assertCanBid($specialist, $order);

        $bid = DB::transaction(function () use ($specialist, $order, $attributes): OrderBid {
            /** @var Order $locked */
            $locked = Order::query()->whereKey($order->id)->lockForUpdate()->firstOrFail();

            $this->assertCanBid($specialist, $locked);

            // Ledger-списание (бонус первым). InsufficientBalanceException → 402,
            // транзакция откатывается.
            $transaction = $this->wallet->chargeForBid($specialist, $locked);

            // При смешанном списании ledger пишет ДВЕ строки (bonus+real),
            // а chargeForBid возвращает лишь последнюю — paid_amount берём
            // из полной цены лида категории, не из одной строки.
            $paidAmount = number_format((float) $locked->category->lead_price_tjs, 2, '.', '');

            $bid = OrderBid::query()->create([
                'order_id' => $locked->id,
                'specialist_id' => $specialist->id,
                'proposed_price_tjs' => $attributes['proposed_price_tjs'] ?? null,
                'message' => $attributes['message'],
                'paid_amount_tjs' => $paidAmount,
                'wallet_transaction_id' => $transaction->id,
                'status' => BidStatus::Sent,
            ]);

            $locked->increment('bids_count');

            return $bid;
        });

        // Чат по отклику (идемпотентно) + пуш клиенту.
        $this->chat->openForBid($bid);

        $client = $order->client;
        if ($client !== null) {
            $tg = ($client->locale ?? 'ru') === 'tg';
            SendPushJob::dispatch(
                $client,
                $tg ? 'Пешниҳоди нав' : 'Новый отклик',
                $tg
                    ? "Усто {$specialist->name} ба фармоиши «{$order->title}» пешниҳод фиристод."
                    : "Мастер {$specialist->name} откликнулся на ваш заказ «{$order->title}».",
                ['type' => 'bid_received', 'order_id' => $order->id, 'bid_id' => $bid->id],
            );
        }

        return $bid;
    }

    /**
     * Клиент выбрал мастера: заказ in_progress, bid accepted (контакты открыты),
     * остальные rejected без возврата, пуш выбранному мастеру.
     */
    public function choose(User $client, Order $order, string $bidId): OrderBid
    {
        $this->assertOwner($client, $order);

        if ($order->status !== OrderStatus::Published) {
            throw ValidationException::withMessages(['order' => 'Выбрать мастера можно только в опубликованном заказе.']);
        }

        $bid = $this->bidOfOrder($order, $bidId);

        if (! in_array($bid->status, [BidStatus::Sent, BidStatus::ViewedByClient, BidStatus::ContactsExchanged], true)) {
            throw ValidationException::withMessages(['bid_id' => 'Отклик уже обработан.']);
        }

        DB::transaction(function () use ($order, $bid): void {
            /** @var Order $locked */
            $locked = Order::query()->whereKey($order->id)->lockForUpdate()->firstOrFail();

            // Перепроверка ПОД блокировкой (аудит H3): параллельный choose()
            // мог уже закрыть заказ, пока эта транзакция ждала блокировку.
            if ($locked->status !== OrderStatus::Published) {
                throw ValidationException::withMessages(['order' => 'Выбрать мастера можно только в опубликованном заказе.']);
            }

            /** @var OrderBid $lockedBid */
            $lockedBid = OrderBid::query()->whereKey($bid->id)->lockForUpdate()->firstOrFail();

            if (! in_array($lockedBid->status, [BidStatus::Sent, BidStatus::ViewedByClient, BidStatus::ContactsExchanged], true)) {
                throw ValidationException::withMessages(['bid_id' => 'Отклик уже обработан.']);
            }

            $locked->forceFill([
                'status' => OrderStatus::InProgress,
                'chosen_specialist_id' => $lockedBid->specialist_id,
            ])->save();

            $lockedBid->forceFill(['status' => BidStatus::Accepted])->save();

            // Остальные отклики — rejected (без возврата: услуга лида оказана).
            OrderBid::query()
                ->where('order_id', $locked->id)
                ->whereKeyNot($lockedBid->id)
                ->whereNotIn('status', [BidStatus::Refunded])
                ->update(['status' => BidStatus::Rejected]);
        });

        $specialist = $bid->specialist;
        if ($specialist !== null) {
            $tg = ($specialist->locale ?? 'ru') === 'tg';
            SendPushJob::dispatch(
                $specialist,
                $tg ? 'Шумо интихоб шудед!' : 'Вас выбрали!',
                $tg
                    ? "Фармоишдиҳанда пешниҳоди шуморо дар фармоиши «{$order->title}» қабул кард. Тамосҳо кушодаанд."
                    : "Клиент выбрал ваш отклик на заказ «{$order->title}». Контакты открыты.",
                ['type' => 'bid_accepted', 'order_id' => $order->id, 'bid_id' => $bid->id],
            );
        }

        return $bid->refresh();
    }

    /**
     * Клиент открывает контакты отклика: chargeForContactOpen (с мастера,
     * идемпотентно в рамках пары), bid contacts_exchanged, пуш мастеру.
     */
    public function openContact(User $client, Order $order, string $bidId): OrderBid
    {
        $this->assertOwner($client, $order);

        if (! in_array($order->status, [OrderStatus::Published, OrderStatus::InProgress], true)) {
            throw ValidationException::withMessages(['order' => 'Заказ закрыт, контакты открыть нельзя.']);
        }

        $bid = $this->bidOfOrder($order, $bidId);

        // Идемпотентность: обмен уже был — повторно не списываем.
        if (in_array($bid->status, [BidStatus::ContactsExchanged, BidStatus::Accepted], true)) {
            return $bid;
        }

        if (! in_array($bid->status, [BidStatus::Sent, BidStatus::ViewedByClient], true)) {
            throw ValidationException::withMessages(['bid_id' => 'По этому отклику нельзя открыть контакты.']);
        }

        DB::transaction(function () use ($order, $bid): void {
            // Контракт Billing: chargeForContactOpen(User $specialist, Order, OrderBid).
            $this->wallet->chargeForContactOpen($bid->specialist, $order, $bid);

            $bid->forceFill(['status' => BidStatus::ContactsExchanged])->save();
        });

        $specialist = $bid->specialist;
        if ($specialist !== null) {
            $tg = ($specialist->locale ?? 'ru') === 'tg';
            SendPushJob::dispatch(
                $specialist,
                $tg ? 'Тамосҳо кушода шуданд' : 'Контакты открыты',
                $tg
                    ? "Фармоишдиҳанда тамосҳоро дар фармоиши «{$order->title}» кушод. Рақами телефон дастрас аст."
                    : "Клиент открыл контакты по заказу «{$order->title}». Телефон клиента доступен.",
                ['type' => 'contacts_exchanged', 'order_id' => $order->id, 'bid_id' => $bid->id],
            );
        }

        return $bid->refresh();
    }

    /**
     * Завершение заказа (только из in_progress): completed_orders_count++ мастера.
     */
    public function complete(User $client, Order $order): Order
    {
        $this->assertOwner($client, $order);

        if ($order->status !== OrderStatus::InProgress) {
            throw ValidationException::withMessages(['order' => 'Завершить можно только заказ в работе.']);
        }

        DB::transaction(function () use ($order): void {
            /** @var Order $locked */
            $locked = Order::query()->whereKey($order->id)->lockForUpdate()->firstOrFail();

            $locked->forceFill(['status' => OrderStatus::Completed])->save();

            if ($locked->chosen_specialist_id !== null) {
                $profile = SpecialistProfile::query()->firstOrCreate(
                    ['user_id' => $locked->chosen_specialist_id],
                    ['service_radius_km' => (int) config('profi.geo.default_radius_km')],
                );
                $profile->increment('completed_orders_count');
            }
        });

        return $order->refresh();
    }

    /**
     * Отмена заказа клиентом-владельцем (published|in_progress): возврат
     * откликов без открытых контактов (sent/viewed/rejected) через refundBid.
     */
    public function cancel(User $client, Order $order): Order
    {
        $this->assertOwner($client, $order);

        return $this->cancelOrder($order);
    }

    /**
     * Отмена заказа админом (Filament): без проверки владельца, но с тем же
     * возвратом откликов — деньги мастеров не должны сгорать (аудит C5).
     */
    public function cancelByAdmin(Order $order): Order
    {
        return $this->cancelOrder($order);
    }

    private function cancelOrder(Order $order): Order
    {
        if (! in_array($order->status, [OrderStatus::Published, OrderStatus::InProgress], true)) {
            throw ValidationException::withMessages(['order' => 'Этот заказ уже нельзя отменить.']);
        }

        DB::transaction(function () use ($order): void {
            /** @var Order $locked */
            $locked = Order::query()->whereKey($order->id)->lockForUpdate()->firstOrFail();

            $locked->forceFill(['status' => OrderStatus::Cancelled])->save();

            $refundable = OrderBid::query()
                ->where('order_id', $locked->id)
                ->whereIn('status', [BidStatus::Sent, BidStatus::ViewedByClient, BidStatus::Rejected])
                ->get();

            foreach ($refundable as $bid) {
                $this->wallet->refundBid($bid);
                $bid->forceFill(['status' => BidStatus::Refunded])->save();
            }
        });

        return $order->refresh();
    }

    private function assertOwner(User $user, Order $order): void
    {
        if ($order->client_id !== $user->id) {
            throw new AuthorizationException('Это не ваш заказ.');
        }
    }

    private function assertCanBid(User $specialist, Order $order): void
    {
        if ($order->status !== OrderStatus::Published) {
            throw ValidationException::withMessages(['order' => 'Заказ не принимает отклики.']);
        }

        if ($order->client_id === $specialist->id) {
            throw ValidationException::withMessages(['order' => 'Нельзя откликнуться на собственный заказ.']);
        }

        $exists = OrderBid::query()
            ->where('order_id', $order->id)
            ->where('specialist_id', $specialist->id)
            ->exists();

        if ($exists) {
            throw ValidationException::withMessages(['bid' => 'Вы уже откликнулись на этот заказ.']);
        }
    }

    private function bidOfOrder(Order $order, string $bidId): OrderBid
    {
        $bid = OrderBid::query()->where('order_id', $order->id)->whereKey($bidId)->first();

        if ($bid === null) {
            throw ValidationException::withMessages(['bid_id' => 'Отклик не найден в этом заказе.']);
        }

        return $bid;
    }
}