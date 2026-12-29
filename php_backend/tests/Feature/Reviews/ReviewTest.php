<?php

declare(strict_types=1);

use App\Enums\OrderStatus;
use App\Modules\Auth\Models\User;
use App\Modules\Orders\Models\Order;
use App\Modules\Reviews\Models\Review;
use App\Modules\Specialist\Models\SpecialistProfile;
use Laravel\Sanctum\Sanctum;

/*
| Wave-2 (агент H): модуль Reviews — отзыв на завершённый заказ (один раз),
| пересчёт рейтинга мастера (job), публичный список отзывов.
*/

function completedOrderFor(User $client, User $specialist): Order
{
    return Order::factory()->for($client, 'client')->create([
        'status' => OrderStatus::Completed,
        'chosen_specialist_id' => $specialist->id,
    ]);
}

it('creates a review for a completed own order and recalculates rating', function (): void {
    $client = User::factory()->create(['name' => 'Фирдавс']);
    $specialist = User::factory()->specialist()->create();
    $profile = SpecialistProfile::factory()->for($specialist, 'user')->create([
        'rating_avg' => '0.00',
        'reviews_count' => 0,
    ]);
    $order = completedOrderFor($client, $specialist);

    Sanctum::actingAs($client);

    $this->postJson('/api/v1/orders/'.$order->id.'/reviews', [
        'rating' => 5,
        'comment' => 'Отличный усто, всё починил!',
    ])
        ->assertCreated()
        ->assertJsonPath('data.rating', 5)
        ->assertJsonPath('data.comment', 'Отличный усто, всё починил!')
        ->assertJsonPath('data.client_name', 'Фирдавс');

    $review = Review::query()->first();

    expect($review)->not->toBeNull()
        ->and($review->order_id)->toBe($order->id)
        ->and($review->specialist_id)->toBe($specialist->id)
        ->and($review->client_id)->toBe($client->id)
        ->and($profile->fresh()->rating_avg)->toBe('5.00')
        ->and($profile->fresh()->reviews_count)->toBe(1);
});

it('recalculates average and count over three reviews', function (): void {
    $specialist = User::factory()->specialist()->create();
    $profile = SpecialistProfile::factory()->for($specialist, 'user')->create([
        'rating_avg' => '0.00',
        'reviews_count' => 0,
    ]);

    foreach ([5, 4, 4] as $rating) {
        $client = User::factory()->create();
        $order = completedOrderFor($client, $specialist);

        Sanctum::actingAs($client);

        $this->postJson('/api/v1/orders/'.$order->id.'/reviews', ['rating' => $rating])
            ->assertCreated();
    }

    expect($profile->fresh()->rating_avg)->toBe('4.33')
        ->and($profile->fresh()->reviews_count)->toBe(3)
        ->and(Review::query()->count())->toBe(3);
});

it('rejects a review on a non-completed order', function (): void {
    $client = User::factory()->create();
    $specialist = User::factory()->specialist()->create();
    $order = Order::factory()->for($client, 'client')->create([
        'status' => OrderStatus::Published,
        'chosen_specialist_id' => $specialist->id,
    ]);

    Sanctum::actingAs($client);

    $this->postJson('/api/v1/orders/'.$order->id.'/reviews', ['rating' => 5])
        ->assertStatus(422);

    expect(Review::query()->count())->toBe(0);
});

it('forbids a review by someone other than the order client', function (): void {
    $specialist = User::factory()->specialist()->create();
    $order = completedOrderFor(User::factory()->create(), $specialist);
    $stranger = User::factory()->create();

    Sanctum::actingAs($stranger);

    $this->postJson('/api/v1/orders/'.$order->id.'/reviews', ['rating' => 5])
        ->assertForbidden();
});

it('allows only one review per order', function (): void {
    $client = User::factory()->create();
    $specialist = User::factory()->specialist()->create();
    SpecialistProfile::factory()->for($specialist, 'user')->create();
    $order = completedOrderFor($client, $specialist);

    Sanctum::actingAs($client);

    $this->postJson('/api/v1/orders/'.$order->id.'/reviews', ['rating' => 5])->assertCreated();
    $this->postJson('/api/v1/orders/'.$order->id.'/reviews', ['rating' => 1])->assertStatus(422);

    expect(Review::query()->count())->toBe(1)
        ->and(Review::query()->first()->rating)->toBe(5);
});

it('validates rating bounds', function (int $rating): void {
    $client = User::factory()->create();
    $specialist = User::factory()->specialist()->create();
    $order = completedOrderFor($client, $specialist);

    Sanctum::actingAs($client);

    $this->postJson('/api/v1/orders/'.$order->id.'/reviews', ['rating' => $rating])
        ->assertStatus(422)
        ->assertJsonValidationErrors('rating');
})->with([0, 6, -1]);

it('serves public paginated reviews with client names and anonymized deleted clients', function (): void {
    $specialist = User::factory()->specialist()->create();
    SpecialistProfile::factory()->for($specialist, 'user')->create();
    $activeClient = User::factory()->create(['name' => 'Далер']);
    $deletedClient = User::factory()->create(['name' => 'Бывший']);

    Review::factory()->create([
        'specialist_id' => $specialist->id,
        'client_id' => $activeClient->id,
        'rating' => 5,
        'comment' => 'Спасибо!',
    ]);
    $anonymized = Review::factory()->create([
        'specialist_id' => $specialist->id,
        'client_id' => $deletedClient->id,
        'rating' => 4,
    ]);

    $deletedClient->delete(); // soft-delete (удаление аккаунта, модуль Auth)

    // Публичный доступ — без токена (Guest Mode).
    $response = $this->getJson('/api/v1/specialists/'.$specialist->id.'/reviews')
        ->assertOk()
        ->assertJsonCount(2, 'data')
        ->assertJsonStructure([
            'data' => [['id', 'rating', 'comment', 'client_name', 'created_at']],
            'meta' => ['total'],
        ]);

    $byId = collect($response->json('data'))->keyBy('id');

    expect($byId[$anonymized->id]['client_name'])->toBe('Удалённый аккаунт')
        ->and(collect($response->json('data'))->pluck('client_name'))->toContain('Далер');
});

it('paginates public reviews with 20 per page (api-contract)', function (): void {
    $specialist = User::factory()->specialist()->create();
    SpecialistProfile::factory()->for($specialist, 'user')->create();

    Review::factory()->count(25)->create(['specialist_id' => $specialist->id]);

    $this->getJson('/api/v1/specialists/'.$specialist->id.'/reviews')
        ->assertOk()
        ->assertJsonCount(20, 'data')
        ->assertJsonPath('meta.per_page', 20)
        ->assertJsonPath('meta.total', 25)
        ->assertJsonPath('meta.last_page', 2);
});

it('returns 404 for reviews of an unknown specialist', function (): void {
    $this->getJson('/api/v1/specialists/01999999-9999-7999-8999-999999999999/reviews')
        ->assertNotFound();
});

it('returns 404 for a non-uuid specialist id without hitting the database', function (): void {
    $this->getJson('/api/v1/specialists/not-a-uuid/reviews')
        ->assertNotFound();
});

it('returns 404 for a non-uuid order id without hitting the database', function (): void {
    $client = User::factory()->create();

    Sanctum::actingAs($client);

    $this->postJson('/api/v1/orders/not-a-uuid/reviews', ['rating' => 5])
        ->assertNotFound();

    expect(Review::query()->count())->toBe(0);
});

it('returns 404 for a review on an unknown order', function (): void {
    $client = User::factory()->create();

    Sanctum::actingAs($client);

    $this->postJson('/api/v1/orders/01999999-9999-7999-8999-999999999999/reviews', ['rating' => 5])
        ->assertNotFound();
});

it('requires authentication to create a review', function (): void {
    $order = completedOrderFor(User::factory()->create(), User::factory()->specialist()->create());

    $this->postJson('/api/v1/orders/'.$order->id.'/reviews', ['rating' => 5])
        ->assertUnauthorized();
});
