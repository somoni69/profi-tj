<?php

declare(strict_types=1);

namespace App\Modules\Orders\Jobs;

use App\Enums\OrderStatus;
use App\Modules\Catalog\Models\Category;
use App\Modules\Orders\Models\Order;
use App\Modules\Specialist\Models\SpecialistProfile;
use App\Modules\Specialist\Models\SpecialistService;
use App\Modules\Specialist\Services\GeoMatching;
use Illuminate\Bus\Queueable;
use Illuminate\Contracts\Queue\ShouldQueue;
use Illuminate\Foundation\Bus\Dispatchable;
use Illuminate\Queue\InteractsWithQueue;
use Illuminate\Queue\SerializesModels;

/**
 * Матчинг опубликованного заказа: активные мастера с услугой по категории
 * заказа (или её родительской) в городе заказа + гео-радиус мастера.
 * Каждому подходящему — SendPushJob (локаль мастера ru/tg).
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

    public function __construct(public Order $order) {}

    public function handle(): void
    {
        $order = $this->order->loadMissing('category');

        if ($order->status !== OrderStatus::Published) {
            return;
        }

        // Услуга по категории заказа или по её родительской категории.
        $categoryIds = array_filter([$order->category_id, $order->category?->parent_id]);

        $profiles = SpecialistProfile::query()
            ->where('is_available', true)
            ->where('user_id', '!=', $order->client_id)
            ->whereHas('user', fn ($q) => $q
                ->where('status', 'active')
                ->where('is_specialist_activated', true)
                ->where('city_id', $order->city_id))
            ->whereIn('user_id', SpecialistService::query()
                ->whereIn('category_id', $categoryIds)
                ->select('user_id'))
            ->with('user')
            ->get();

        $orderLat = $order->location_latitude !== null ? (float) $order->location_latitude : null;
        $orderLng = $order->location_longitude !== null ? (float) $order->location_longitude : null;
        $defaultRadius = (int) config('profi.geo.default_radius_km');

        foreach ($profiles as $profile) {
            // Гео-радиус: если у заказа есть координаты — проверяем радиус мастера
            // (мастер без базовой точки матчится на уровне города).
            if ($orderLat !== null && $orderLng !== null) {
                $within = GeoMatching::isWithinRadius(
                    $profile->base_latitude !== null ? (float) $profile->base_latitude : null,
                    $profile->base_longitude !== null ? (float) $profile->base_longitude : null,
                    $orderLat,
                    $orderLng,
                    (float) ($profile->service_radius_km ?: $defaultRadius),
                );

                if (! $within) {
                    continue;
                }
            }

            [$title, $body] = $this->message($order, $profile->user->locale ?? 'ru');

            SendPushJob::dispatch($profile->user, $title, $body, [
                'type' => 'order_published',
                'order_id' => $order->id,
            ]);
        }
    }

    /**
     * «Новый заказ в категории X: title, бюджет Y сомони» (ru/tg).
     *
     * @return array{0: string, 1: string}
     */
    private function message(Order $order, string $locale): array
    {
        /** @var Category|null $category */
        $category = $order->category;
        $budget = $order->budget_tjs !== null ? $order->budget_tjs : null;

        if ($locale === 'tg') {
            $categoryName = $category?->name_tg ?? '';
            $body = "Фармоиши нав дар категорияи {$categoryName}: {$order->title}, "
                .($budget !== null ? "буҷет {$budget} сомонӣ" : 'буҷет шартномавӣ');

            return ['Фармоиши нав', $body];
        }

        $categoryName = $category?->name_ru ?? '';
        $body = "Новый заказ в категории {$categoryName}: {$order->title}, "
            .($budget !== null ? "бюджет {$budget} сомони" : 'бюджет договорной');

        return ['Новый заказ', $body];
    }
}
