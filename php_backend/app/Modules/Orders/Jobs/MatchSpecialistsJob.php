<?php

declare(strict_types=1);

namespace App\Modules\Orders\Jobs;

use App\Enums\OrderStatus;
use App\Modules\Catalog\Contracts\CatalogReader;
use App\Modules\Catalog\DTOs\CategoryPricing;
use App\Modules\Orders\Models\Order;
use App\Modules\Specialist\Contracts\SpecialistDirectory;
use App\Support\Queue\QueueName;
use Illuminate\Bus\Queueable;
use Illuminate\Contracts\Queue\ShouldQueue;
use Illuminate\Foundation\Bus\Dispatchable;
use Illuminate\Queue\InteractsWithQueue;
use Illuminate\Queue\SerializesModels;

/**
 * Матчинг опубликованного заказа: активные мастера с услугой по категории
 * заказа (или её родительской) в городе заказа + гео-радиус мастера.
 * Каждому подходящему — SendPushJob (локаль мастера ru/tg).
 * У доставки есть ключ дедупликации (заказ + мастер): повторный запуск
 * джобы (ретрай) не отправляет второе уведомление.
 */
class MatchSpecialistsJob implements ShouldQueue
{
    use Dispatchable;
    use InteractsWithQueue;
    use Queueable;
    use SerializesModels;

    public int $tries = 3;

    /** @var list<int> */
    public array $backoff = [10, 30, 60];

    public int $timeout = 30;

    public bool $deleteWhenMissingModels = true;

    public function __construct(public Order $order) {}

    public function handle(): void
    {
        /** @var CatalogReader $catalog */
        $catalog = app(CatalogReader::class);
        /** @var SpecialistDirectory $specialists */
        $specialists = app(SpecialistDirectory::class);

        $order = $this->order;

        if ($order->status !== OrderStatus::Published) {
            return;
        }

        $pricing = $catalog->pricing($order->category_id);
        $categoryIds = array_values(array_filter([
            $order->category_id,
            $pricing?->parentId,
        ]));

        $masters = $specialists->mastersToNotify(
            cityId: $order->city_id,
            exceptUserId: $order->client_id,
            categoryIds: $categoryIds,
            latitude: $order->location_latitude !== null ? (float) $order->location_latitude : null,
            longitude: $order->location_longitude !== null ? (float) $order->location_longitude : null,
        );

        foreach ($masters as $master) {
            [$title, $body] = $this->message($order, $pricing, $master->locale ?? 'ru');

            // Ключ доставки — на пару (заказ, мастер): повторный запуск джобы
            // (ретрай) не должен слать второе уведомление тому же мастеру.
            // Очередь low: рассылка на сотни мастеров не должна задерживать
            // личные уведомления.
            SendPushJob::dispatch($master, $title, $body, [
                'type' => 'order_published',
                'order_id' => $order->id,
            ], dedupeKey: "order:{$order->id}:order_published:{$master->id}")->onQueue(QueueName::LOW);
        }
    }

    /**
     * «Новый заказ в категории X: title, бюджет Y сомони» (ru/tg).
     *
     * @return array{0: string, 1: string}
     */
    private function message(Order $order, ?CategoryPricing $pricing, string $locale): array
    {
        $budget = $order->budget_tjs !== null ? $order->budget_tjs : null;

        if ($locale === 'tg') {
            $categoryName = $pricing?->nameTg ?? '';
            $body = "Фармоиши нав дар категорияи {$categoryName}: {$order->title}, "
                .($budget !== null ? "буҷет {$budget} сомонӣ" : 'буҷет шартномавӣ');

            return ['Фармоиши нав', $body];
        }

        $categoryName = $pricing?->nameRu ?? '';
        $body = "Новый заказ в категории {$categoryName}: {$order->title}, "
            .($budget !== null ? "бюджет {$budget} сомони" : 'бюджет договорной');

        return ['Новый заказ', $body];
    }
}
