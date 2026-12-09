<?php

declare(strict_types=1);

use App\Enums\OrderStatus;
use App\Modules\Auth\Models\User;
use App\Modules\Orders\Models\Order;
use App\Modules\Reviews\Events\SpecialistRatingUpdated;
use App\Modules\Reviews\Jobs\RecalculateSpecialistRating;
use App\Modules\Reviews\Models\Review;
use App\Modules\Specialist\Models\SpecialistProfile;
use Laravel\Sanctum\Sanctum;

/*
| H3: job считал Review::pluck('rating') ВНЕ транзакции и вез снимок в событии,
| а слушатель писал его под блокировкой. Два отзыва подряд → два job'а;
| если последним выполнялся тот, что прочитал N-1 отзывов, рейтинг оставался
| устаревшим навсегда. Теперь агрегат считается внутри транзакции слушателя.
*/

it('applies the fresh aggregate even when the event was built before the second review', function (): void {
    $specialist = User::factory()->specialist()->create();
    $profile = SpecialistProfile::factory()->for($specialist, 'user')->create([
        'rating_avg' => '0.00',
        'reviews_count' => 0,
    ]);

    Review::factory()->create(['specialist_id' => $specialist->id, 'rating' => 5]);

    // Событие «заготовлено», когда в базе был один отзыв...
    $event = new SpecialistRatingUpdated($specialist->id);

    // ...но доставлено уже после второго.
    Review::factory()->create(['specialist_id' => $specialist->id, 'rating' => 2]);

    event($event);

    expect($profile->fresh()->rating_avg)->toBe('3.50')
        ->and($profile->fresh()->reviews_count)->toBe(2);
});

it('leaves the correct final average when two recalculation jobs run for one master', function (): void {
    $specialist = User::factory()->specialist()->create();
    $profile = SpecialistProfile::factory()->for($specialist, 'user')->create([
        'rating_avg' => '0.00',
        'reviews_count' => 0,
    ]);

    Review::factory()->create(['specialist_id' => $specialist->id, 'rating' => 5]);
    Review::factory()->create(['specialist_id' => $specialist->id, 'rating' => 2]);

    // Оба job'а доходят до слушателя уже после коммита обоих отзывов —
    // порядок выполнения не важен, снимок не устаревает.
    (new RecalculateSpecialistRating($specialist->id))->handle();
    (new RecalculateSpecialistRating($specialist->id))->handle();

    expect($profile->fresh()->rating_avg)->toBe('3.50')
        ->and($profile->fresh()->reviews_count)->toBe(2);
});

it('keeps the average correct when two clients review the same master back to back', function (): void {
    $specialist = User::factory()->specialist()->create();
    $profile = SpecialistProfile::factory()->for($specialist, 'user')->create([
        'rating_avg' => '0.00',
        'reviews_count' => 0,
    ]);

    foreach ([5, 2] as $rating) {
        $client = User::factory()->create();
        $order = Order::factory()->for($client, 'client')->create([
            'status' => OrderStatus::Completed,
            'chosen_specialist_id' => $specialist->id,
        ]);

        Sanctum::actingAs($client);

        $this->postJson('/api/v1/orders/'.$order->id.'/reviews', ['rating' => $rating])
            ->assertCreated();
    }

    expect($profile->fresh()->rating_avg)->toBe('3.50')
        ->and($profile->fresh()->reviews_count)->toBe(2)
        ->and(Review::query()->count())->toBe(2);
});

it('does not load review rows into php when recalculating', function (): void {
    $specialist = User::factory()->specialist()->create();
    SpecialistProfile::factory()->for($specialist, 'user')->create();

    Review::factory()->count(5)->create(['specialist_id' => $specialist->id, 'rating' => 4]);

    \Illuminate\Support\Facades\DB::flushQueryLog();
    \Illuminate\Support\Facades\DB::enableQueryLog();

    (new RecalculateSpecialistRating($specialist->id))->handle();

    $selects = collect(\Illuminate\Support\Facades\DB::getQueryLog())
        ->pluck('query')
        ->filter(fn (string $query): bool => str_contains(strtolower($query), 'from "reviews"'));

    // Один агрегирующий запрос без подъёма строк.
    expect($selects)->toHaveCount(1)
        ->and($selects->first())->toContain('avg');
});
