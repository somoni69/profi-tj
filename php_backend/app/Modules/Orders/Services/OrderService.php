<?php

declare(strict_types=1);

namespace App\Modules\Orders\Services;

use App\Enums\BidStatus;
use App\Enums\OrderStatus;
use App\Enums\UserStatus;
use App\Modules\Auth\Models\User;
use App\Modules\Billing\Contracts\WalletServiceInterface;
use App\Modules\Billing\DTOs\BidCharge;
use App\Modules\Billing\DTOs\BidRefund;
use App\Modules\Billing\DTOs\ContactOpenCharge;
use App\Modules\Billing\Exceptions\InsufficientBalanceException;
use App\Modules\Billing\Exceptions\RefundNotAllowedException;
use App\Modules\Catalog\Contracts\CatalogReader;
use App\Modules\Chat\Contracts\ChatServiceInterface;
use App\Modules\Chat\DTOs\BidChat;
use App\Modules\Orders\Events\OrderPublished;
use App\Modules\Orders\Exceptions\ContactPaymentFailedException;
use App\Modules\Orders\Jobs\SendPushJob;
use App\Modules\Orders\Models\Order;
use App\Modules\Orders\Models\OrderAttachment;
use App\Modules\Orders\Models\OrderBid;
use App\Modules\Specialist\Contracts\SpecialistDirectory;
use App\Support\Contracts\NotificationFeed;
use App\Support\Geo\GeoMatching;
use App\Support\Media\PhotoMetadata;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Storage;
use Illuminate\Validation\ValidationException;
use Throwable;

/**
 * Бизнес-ядро заказов: публикация, платные отклики, выбор мастера,
 * открытие контактов, завершение и отмена со статусными переходами.
 *
 * Деньги — только через WalletServiceInterface (ledger модуля Billing);
 * чат — через ChatServiceInterface; уведомления — лента и SendPushJob (notify).
 * InsufficientBalanceException (402) пробрасывается наверх (renderable).
 */
class OrderService
{
    public function __construct(
        private readonly WalletServiceInterface $wallet,
        private readonly ChatServiceInterface $chat,
        private readonly GeoMatching $geo,
        private readonly CatalogReader $catalog,
        private readonly SpecialistDirectory $specialists,
        private readonly NotificationFeed $feed,
    ) {}

    /**
     * Создать заказ (published) + фото в public_media + событие OrderPublished.
     *
     * @param  array<string, mixed>  $attributes
     * @param  array<int, UploadedFile>  $photos
     */
    public function create(User $client, array $attributes, array $photos = []): Order
    {
        /** @var list<string> $storedKeys */
        $storedKeys = [];

        try {
            $order = $this->persistOrder($client, $attributes, $photos, $storedKeys);
        } catch (Throwable $e) {
            // Заказ откатился: уже загруженные файлы не должны остаться сиротами.
            if ($storedKeys !== []) {
                rescue(function () use ($storedKeys): void {
                    Storage::disk('public_media')->delete($storedKeys);
                });
            }

            throw $e;
        }

        // После коммита: job матчинга увидит заказ в БД.
        event(new OrderPublished($order));

        return $order;
    }

    /**
     * @param  array<string, mixed>  $attributes
     * @param  array<int, UploadedFile>  $photos
     * @param  list<string>  $storedKeys  ключи записанных файлов (для очистки при сбое)
     */
    private function persistOrder(User $client, array $attributes, array $photos, array &$storedKeys): Order
    {
        return DB::transaction(function () use ($client, $attributes, $photos, &$storedKeys): Order {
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
                PhotoMetadata::strip($photo);
                $key = $photo->store("orders/{$order->id}", 'public_media');

                // Диск настроен с throw = false: сбой записи приходит как false.
                if ($key === false) {
                    throw ValidationException::withMessages([
                        'photos' => 'Не удалось сохранить фото. Попробуйте ещё раз.',
                    ]);
                }

                $storedKeys[] = $key;

                OrderAttachment::query()->create([
                    'order_id' => $order->id,
                    's3_key' => $key,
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
    }

    /**
     * Удалить загруженные фото, на которые не ссылается ни одно вложение:
     * внешняя транзакция откатилась уже после create(). Best-effort.
     *
     * @param  list<string>  $keys
     */
    public function discardOrphanPhotos(array $keys): void
    {
        if ($keys === []) {
            return;
        }

        rescue(function () use ($keys): void {
            $attached = OrderAttachment::query()->whereIn('s3_key', $keys)->pluck('s3_key')->all();
            $orphans = array_values(array_diff($keys, $attached));

            if ($orphans !== []) {
                Storage::disk('public_media')->delete($orphans);
            }
        });
    }

    /**
     * Платный отклик мастера. Списывает lead_price через WalletService,
     * создаёт OrderBid, открывает чат, пуш клиенту.
     *
     * @param  array<string, mixed>  $attributes
     */
    public function placeBid(User $specialist, Order $order, array $attributes): OrderBid
    {
        $bid = $this->createBid($specialist, $order, $attributes);
        $this->openBidChat($bid);
        $this->notifyClientOfBid($bid, $specialist, $order);

        return $bid;
    }

    /**
     * Списание и строка отклика. Чат и пуш — снаружи, после коммита.
     *
     * @param  array<string, mixed>  $attributes
     */
    public function createBid(User $specialist, Order $order, array $attributes): OrderBid
    {
        abort_unless($specialist->is_specialist_activated, 403, 'Отклики доступны только активированному мастеру.');

        $this->assertCanBid($specialist, $order);

        return DB::transaction(function () use ($specialist, $order, $attributes): OrderBid {
            /** @var Order $locked */
            $locked = Order::query()->whereKey($order->id)->lockForUpdate()->firstOrFail();

            $this->assertCanBid($specialist, $locked);

            $pricing = $this->catalog->pricing($locked->category_id);

            if ($pricing === null) {
                // Категория заказа не найдена, отключена или корневая —
                // цены отклика у неё нет.
                throw ValidationException::withMessages(['category_id' => 'Категория заказа недоступна.']);
            }

            // Ledger-списание (бонус первым). InsufficientBalanceException → 402,
            // транзакция откатывается.
            $transaction = $this->wallet->chargeForBid(new BidCharge(
                specialistId: $specialist->id,
                orderId: $locked->id,
                amountTjs: $pricing->leadPriceTjs,
                orderTitle: $locked->title,
            ));

            // При смешанном списании ledger пишет ДВЕ строки (bonus+real),
            // а chargeForBid возвращает лишь последнюю — paid_amount берём
            // из полной цены лида категории, не из одной строки.
            $paidAmount = $pricing->leadPriceTjs;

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
        }, 3);
    }

    public function openBidChat(OrderBid $bid): void
    {
        $bid->loadMissing('order');

        $this->chat->openForBid(new BidChat(
            orderId: $bid->order_id,
            clientId: (string) $bid->order->client_id,
            specialistId: $bid->specialist_id,
        ));
    }

    public function notifyClientOfBid(OrderBid $bid, User $specialist, Order $order): void
    {
        $client = $order->client;
        if ($client === null) {
            return;
        }

        $this->notify(
            $client,
            'bid_received',
            ['Новый отклик', "Мастер {$specialist->name} откликнулся на ваш заказ «{$order->title}»."],
            ['Пешниҳоди нав', "Усто {$specialist->name} ба фармоиши «{$order->title}» пешниҳод фиристод."],
            ['order_id' => $order->id, 'bid_id' => $bid->id],
            actorId: $specialist->id,
        );
    }

    /**
     * Владелец просмотрел отклики: sent → viewed_by_client. Возвращает число
     * отмеченных.
     */
    public function markBidsViewed(Order $order): int
    {
        return DB::transaction(function () use ($order): int {
            // Сначала заказ, потом отклики — тот же порядок, что в choose() и
            // cancel(): обратный порядок даёт взаимную блокировку.
            Order::query()->whereKey($order->id)->lockForUpdate()->firstOrFail();

            return OrderBid::query()
                ->where('order_id', $order->id)
                ->where('status', BidStatus::Sent)
                ->update(['status' => BidStatus::ViewedByClient]);
        }, 3);
    }

    /**
     * Клиент выбрал мастера: заказ in_progress, bid accepted (контакты открыты),
     * остальные rejected, пуши выбранному и отклонённым мастерам.
     *
     * Выбор открывает контакты, поэтому стоит мастеру столько же, сколько
     * open-contact; уже открытый контакт второй раз не оплачивается.
     * Отклонённым отклик здесь не возвращается: возврат делает крон через
     * 48 ч после отклика (RefundExpiredBidsAction) или отмена заказа.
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

        // Отклонённые отклики собираем ДО массового update: после него
        // адресатов пуша из БД уже не восстановить.
        $rejectedBids = collect();

        try {
            DB::transaction(function () use ($order, $bid, &$rejectedBids): void {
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

                // Заблокированного или удалённого мастера выбрать нельзя.
                $this->assertSpecialistAvailable($bid);

                if ($lockedBid->status !== BidStatus::ContactsExchanged) {
                    $this->chargeContactOpen($locked, $lockedBid);
                }

                $locked->forceFill([
                    'status' => OrderStatus::InProgress,
                    'chosen_specialist_id' => $lockedBid->specialist_id,
                ])->save();

                $lockedBid->forceFill(['status' => BidStatus::Accepted])->save();

                $rejectedBids = OrderBid::query()
                    ->where('order_id', $locked->id)
                    ->whereKeyNot($lockedBid->id)
                    ->whereIn('status', [BidStatus::Sent, BidStatus::ViewedByClient])
                    ->get(['id', 'specialist_id']);

                // Только ещё не открытые отклики → rejected. ContactsExchanged
                // не трогаем: иначе cancel вернёт деньги за уже открытый контакт.
                OrderBid::query()
                    ->where('order_id', $locked->id)
                    ->whereKeyNot($lockedBid->id)
                    ->whereIn('status', [BidStatus::Sent, BidStatus::ViewedByClient])
                    ->update(['status' => BidStatus::Rejected]);
            }, 3);
        } catch (ContactPaymentFailedException $e) {
            $this->notifyContactPaymentFailed($e->bid, $order);

            throw $e;
        }

        $specialist = $bid->specialist;
        if ($specialist !== null) {
            $this->notify(
                $specialist,
                'bid_accepted',
                ['Вас выбрали!', "Клиент выбрал ваш отклик на заказ «{$order->title}». Контакты открыты."],
                ['Шумо интихоб шудед!', "Фармоишдиҳанда пешниҳоди шуморо дар фармоиши «{$order->title}» қабул кард. Тамосҳо кушодаанд."],
                ['order_id' => $order->id, 'bid_id' => $bid->id],
            );
        }

        $rejectedSpecialists = User::query()
            ->whereIn('id', $rejectedBids->pluck('specialist_id'))
            ->get()
            ->keyBy('id');

        foreach ($rejectedBids as $rejectedBid) {
            $rejectedSpecialist = $rejectedSpecialists->get($rejectedBid->specialist_id);

            if ($rejectedSpecialist === null) {
                continue;
            }

            $this->notify(
                $rejectedSpecialist,
                'bid_rejected',
                ['Ваш отклик отклонён', "Клиент выбрал другого мастера для заказа «{$order->title}»."],
                ['Пешниҳоди шумо рад шуд', "Фармоишдиҳанда устои дигарро барои фармоиши «{$order->title}» интихоб кард."],
                ['order_id' => $order->id, 'bid_id' => $rejectedBid->id],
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
        try {
            $exchange = $this->exchangeContacts($client, $order, $bidId);
        } catch (ContactPaymentFailedException $e) {
            $this->notifyContactPaymentFailed($e->bid, $order);

            throw $e;
        }

        if ($exchange['changed']) {
            $this->notifyContactOpened($exchange['bid'], $order);
        }

        return $exchange['bid'];
    }

    /**
     * Списание за открытие контакта и смена статуса. Пуш — после коммита.
     * ContactPaymentFailedException: мастера предупреждает вызывающий, когда
     * откатится его внешняя транзакция (notifyContactPaymentFailed).
     *
     * @return array{bid: OrderBid, changed: bool}
     */
    public function exchangeContacts(User $client, Order $order, string $bidId): array
    {
        $this->assertOwner($client, $order);

        if (! in_array($order->status, [OrderStatus::Published, OrderStatus::InProgress], true)) {
            throw ValidationException::withMessages(['order' => 'Заказ закрыт, контакты открыть нельзя.']);
        }

        $bid = $this->bidOfOrder($order, $bidId);

        // Идемпотентность: обмен уже был — повторно не списываем.
        if (in_array($bid->status, [BidStatus::ContactsExchanged, BidStatus::Accepted], true)) {
            return ['bid' => $bid, 'changed' => false];
        }

        if (! in_array($bid->status, [BidStatus::Sent, BidStatus::ViewedByClient], true)) {
            throw ValidationException::withMessages(['bid_id' => 'По этому отклику нельзя открыть контакты.']);
        }

        $changed = false;

        DB::transaction(function () use ($order, $bid, &$changed): void {
            /** @var Order $locked */
            $locked = Order::query()->whereKey($order->id)->lockForUpdate()->firstOrFail();

            if (! in_array($locked->status, [OrderStatus::Published, OrderStatus::InProgress], true)) {
                throw ValidationException::withMessages(['order' => 'Заказ закрыт, контакты открыть нельзя.']);
            }

            /** @var OrderBid $lockedBid */
            $lockedBid = OrderBid::query()->whereKey($bid->id)->lockForUpdate()->firstOrFail();

            if (in_array($lockedBid->status, [BidStatus::ContactsExchanged, BidStatus::Accepted], true)) {
                return;
            }

            if (! in_array($lockedBid->status, [BidStatus::Sent, BidStatus::ViewedByClient], true)) {
                throw ValidationException::withMessages(['bid_id' => 'По этому отклику нельзя открыть контакты.']);
            }

            $this->assertSpecialistAvailable($lockedBid);

            $this->chargeContactOpen($locked, $lockedBid);

            $lockedBid->forceFill(['status' => BidStatus::ContactsExchanged])->save();
            $changed = true;
        }, 3);

        $bid->refresh();

        return ['bid' => $bid, 'changed' => $changed];
    }

    /**
     * Списание contact_open_price с мастера. Вызывать только внутри транзакции,
     * под блокировкой заказа и отклика.
     */
    private function chargeContactOpen(Order $order, OrderBid $bid): void
    {
        // Категорию могли отключить уже после публикации: живой заказ клиент
        // всё равно должен довести до конца.
        $pricing = $this->catalog->pricingForExistingOrder($order->category_id);

        if ($pricing === null) {
            throw ValidationException::withMessages(['order' => 'Категория заказа недоступна.']);
        }

        // Нулевая цена открытия контакта (аудит H1): WalletService::debit()
        // бросает RuntimeException на сумме <= 0 → постоянный 500.
        // Контакт открываем, но деньги не трогаем.
        if ((float) $pricing->contactOpenPriceTjs <= 0) {
            return;
        }

        try {
            $this->wallet->chargeForContactOpen(new ContactOpenCharge(
                specialistId: $bid->specialist_id,
                orderId: $order->id,
                bidId: $bid->id,
                amountTjs: $pricing->contactOpenPriceTjs,
                orderTitle: $order->title,
            ));
        } catch (InsufficientBalanceException) {
            // Списание идёт с кошелька МАСТЕРА, а вызывает его КЛИЕНТ
            // (аудит M4): 402 «пополните кошелёк» он исправить не может.
            throw ContactPaymentFailedException::forBid($bid);
        }
    }

    /**
     * Мастеру не хватило денег на открытие контакта: иначе он не узнает, что
     * теряет заказ. Вызывать после отката транзакции, запись внутри неё стёрлась бы.
     *
     * Ключ — отклик и день: повторные нажатия клиента не спамят, а завтрашняя
     * попытка напомнит ещё раз. Best-effort: ответ клиенту остаётся 422.
     */
    public function notifyContactPaymentFailed(OrderBid $bid, Order $order): void
    {
        rescue(function () use ($bid, $order): void {
            $specialist = $bid->specialist;

            if ($specialist === null) {
                return;
            }

            $this->notify(
                $specialist,
                'contact_payment_failed',
                ['Пополните баланс', "Клиент хочет выбрать вас для заказа «{$order->title}», но на балансе не хватает денег на открытие контакта. Пополните баланс."],
                ['Тавозунро пур кунед', "Фармоишдиҳанда мехоҳад шуморо барои фармоиши «{$order->title}» интихоб кунад, аммо маблағи тавозун барои кушодани тамос намерасад. Тавозунро пур кунед."],
                ['order_id' => $order->id, 'bid_id' => $bid->id],
                dedupeKey: "bid:{$bid->id}:contact_payment_failed:".now()->toDateString(),
            );
        });
    }

    public function notifyContactOpened(OrderBid $bid, Order $order): void
    {
        $specialist = $bid->specialist;

        if ($specialist === null) {
            return;
        }

        $this->notify(
            $specialist,
            'contacts_exchanged',
            ['Контакты открыты', "Клиент открыл контакты по заказу «{$order->title}». Телефон клиента доступен."],
            ['Тамосҳо кушода шуданд', "Фармоишдиҳанда тамосҳоро дар фармоиши «{$order->title}» кушод. Рақами телефон дастрас аст."],
            ['order_id' => $order->id, 'bid_id' => $bid->id],
        );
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

            if ($locked->status !== OrderStatus::InProgress) {
                throw ValidationException::withMessages(['order' => 'Завершить можно только заказ в работе.']);
            }

            $locked->forceFill(['status' => OrderStatus::Completed])->save();

            if ($locked->chosen_specialist_id !== null) {
                $this->specialists->incrementCompletedOrders($locked->chosen_specialist_id);
            }
        }, 3);

        $order->refresh();

        if ($order->chosen_specialist_id !== null) {
            $this->notifyMasters(
                $order,
                [$order->chosen_specialist_id],
                'order_completed',
                ['Заказ выполнен', "Клиент отметил заказ «{$order->title}» выполненным."],
                ['Фармоиш иҷро шуд', "Фармоишдиҳанда фармоиши «{$order->title}»-ро иҷрошуда қайд кард."],
            );
        }

        return $order;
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

    /**
     * Отмена брошенного заказа (команда orders:cancel-stale): только пока
     * мастер не выбран. Если клиент успел выбрать или отменить —
     * ValidationException, заказ не трогаем.
     */
    public function cancelStale(Order $order): Order
    {
        $order = $this->cancelOrder($order, [OrderStatus::Published]);

        $client = $order->client;

        if ($client !== null) {
            $this->notify(
                $client,
                'order_expired',
                ['Заказ закрыт', "Заказ «{$order->title}» закрыт: мастер не был выбран вовремя."],
                ['Фармоиш баста шуд', "Фармоиши «{$order->title}» баста шуд: усто сари вақт интихоб нашуд."],
                ['order_id' => $order->id],
            );
        }

        return $order;
    }

    /**
     * @param  array<int, OrderStatus>  $from  статусы, из которых отмена разрешена
     */
    private function cancelOrder(Order $order, array $from = [OrderStatus::Published, OrderStatus::InProgress]): Order
    {
        if (! in_array($order->status, $from, true)) {
            throw ValidationException::withMessages(['order' => 'Этот заказ уже нельзя отменить.']);
        }

        /** @var list<string> $recipientIds */
        $recipientIds = [];

        DB::transaction(function () use ($order, $from, &$recipientIds): void {
            /** @var Order $locked */
            $locked = Order::query()->whereKey($order->id)->lockForUpdate()->firstOrFail();

            if (! in_array($locked->status, $from, true)) {
                throw ValidationException::withMessages(['order' => 'Этот заказ уже нельзя отменить.']);
            }

            $locked->forceFill(['status' => OrderStatus::Cancelled])->save();

            // Адресаты пуша: все откликнувшиеся и выбранный мастер.
            $recipientIds = OrderBid::query()
                ->where('order_id', $locked->id)
                ->pluck('specialist_id')
                ->push($locked->chosen_specialist_id)
                ->filter()
                ->unique()
                ->values()
                ->all();

            $refundable = OrderBid::query()
                ->where('order_id', $locked->id)
                ->whereIn('status', [BidStatus::Sent, BidStatus::ViewedByClient, BidStatus::Rejected])
                // Кошельки блокируются по одному: общий порядок исключает взаимную
                // блокировку двух отмен с одними и теми же мастерами.
                ->orderBy('specialist_id')
                ->get();

            foreach ($refundable as $bid) {
                try {
                    $this->wallet->refundBid(new BidRefund(
                        bidId: $bid->id,
                        specialistId: $bid->specialist_id,
                        orderId: $bid->order_id,
                        status: $bid->status,
                        walletTransactionId: $bid->wallet_transaction_id,
                    ));
                } catch (RefundNotAllowedException) {
                    // Контакты уже открыты — лид оказан, статус не переписываем в refunded.
                    continue;
                }

                $bid->forceFill(['status' => BidStatus::Refunded])->save();
            }
        }, 3);

        $order->refresh();

        $this->notifyMasters(
            $order,
            $recipientIds,
            'order_cancelled',
            ['Заказ отменён', "Заказ «{$order->title}» отменён."],
            ['Фармоиш бекор шуд', "Фармоиши «{$order->title}» бекор карда шуд."],
        );

        return $order;
    }

    /**
     * Уведомление мастерам по заказу, после коммита. Заблокированным и
     * удалённым не шлём. Best-effort: статус уже сменён и деньги возвращены,
     * сбой уведомления не должен превращаться в 500.
     *
     * @param  list<string>  $specialistIds
     * @param  array{0: string, 1: string}  $ru  заголовок и текст
     * @param  array{0: string, 1: string}  $tg  заголовок и текст
     */
    private function notifyMasters(Order $order, array $specialistIds, string $type, array $ru, array $tg): void
    {
        if ($specialistIds === []) {
            return;
        }

        rescue(function () use ($order, $specialistIds, $type, $ru, $tg): void {
            $masters = User::query()
                ->whereIn('id', $specialistIds)
                ->where('status', UserStatus::Active)
                ->get();

            foreach ($masters as $master) {
                $this->notify(
                    $master,
                    $type,
                    $ru,
                    $tg,
                    ['order_id' => $order->id],
                    dedupeKey: "order:{$order->id}:{$type}:{$master->id}",
                );
            }
        });
    }

    /**
     * Событие заказа одному человеку: запись в ленту и push, на его языке.
     *
     * @param  array{0: string, 1: string}  $ru  заголовок и текст
     * @param  array{0: string, 1: string}  $tg  заголовок и текст
     * @param  array<string, string>  $data
     */
    private function notify(
        User $user,
        string $type,
        array $ru,
        array $tg,
        array $data,
        ?string $actorId = null,
        ?string $dedupeKey = null,
    ): void {
        [$title, $body] = ($user->locale ?? 'ru') === 'tg' ? $tg : $ru;

        $this->feed->record($user, $type, $title, $body, $data, $actorId, $dedupeKey);

        SendPushJob::dispatch($user, $title, $body, ['type' => $type, ...$data], $dedupeKey)->afterCommit();
    }

    /**
     * Категории заказов, подходящих мастеру: его услуги + родительские
     * категории услуг (заказ в корне) + подкатегории услуг (мастер в корне).
     *
     * Единый источник правды для ленты (OrderController::feed),
     * показа заказа (OrderController::show) и проверки отклика (B-L6):
     * иначе появится заказ, который мастер не видит, но может оплатить.
     *
     * @return array<int, string>
     */
    public function matchingCategoryIds(string $userId): array
    {
        return $this->catalog->withRelatives($this->specialists->serviceCategoryIds($userId));
    }

    private function assertOwner(User $user, Order $order): void
    {
        // Чужой заказ — как будто не существует: 404, а не 403 (B-L1).
        // Иначе по коду ответа можно перебором UUID узнать, какие заказы существуют.
        abort_unless($order->client_id === $user->id, 404, 'Заказ не найден.');
    }

    private function assertCanBid(User $specialist, Order $order): void
    {
        if ($order->status !== OrderStatus::Published) {
            throw ValidationException::withMessages(['order' => 'Заказ не принимает отклики.']);
        }

        if ($order->client_id === $specialist->id) {
            throw ValidationException::withMessages(['order' => 'Нельзя откликнуться на собственный заказ.']);
        }

        // Заказ заблокированного или удалённого клиента скрыт из ленты:
        // платный отклик на него тоже не принимаем.
        if ($order->client?->status !== UserStatus::Active) {
            throw ValidationException::withMessages(['order' => 'Заказ не принимает отклики.']);
        }

        // Заказ вне категорий услуг мастера не виден в его ленте и не открывается
        // в GET /orders/{id}, но отклик на него раньше списывал деньги вслепую (B-L6).
        // Проверяем ДО списания средств — внутри той же транзакции, что и заказ.
        if (! in_array($order->category_id, $this->matchingCategoryIds($specialist->id), true)) {
            throw ValidationException::withMessages([
                'order' => 'Отклик доступен только по категориям ваших услуг.',
            ]);
        }

        $exists = OrderBid::query()
            ->where('order_id', $order->id)
            ->where('specialist_id', $specialist->id)
            ->exists();

        if ($exists) {
            throw ValidationException::withMessages(['bid' => 'Вы уже откликнулись на этот заказ.']);
        }
    }

    private function assertSpecialistAvailable(OrderBid $bid): void
    {
        if ($bid->specialist?->status !== UserStatus::Active) {
            throw ValidationException::withMessages(['bid_id' => 'Этот мастер сейчас недоступен.']);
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
