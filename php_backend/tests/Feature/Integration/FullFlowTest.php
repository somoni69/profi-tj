<?php

declare(strict_types=1);

use App\Enums\BidStatus;
use App\Enums\OrderStatus;
use App\Enums\UserStatus;
use App\Modules\Auth\Models\User;
use App\Modules\Billing\Models\ResponseEntry;
use App\Modules\Catalog\Models\Category;
use App\Modules\Catalog\Models\City;
use App\Modules\Chat\Models\Chat;
use App\Modules\Orders\Models\Order;
use App\Modules\Orders\Models\OrderBid;
use App\Modules\Specialist\Models\SpecialistProfile;
use App\Modules\Specialist\Models\SpecialistService;
use App\Modules\Verification\Models\PassportVerification;
use Database\Seeders\TajikistanCatalogSeeder;
use Illuminate\Support\Facades\Storage;
use Tests\Feature\Specialist\Support\CreatesMasters;

beforeEach(function (): void {
    $this->seed(TajikistanCatalogSeeder::class);
    Storage::fake('public_media');
    Storage::fake('private_kyc');
});

function leafCategory(): Category
{
    return Category::query()->whereNotNull('parent_id')->orderBy('sort_order')->firstOrFail();
}

function makeSpecialist(int $responses = 10): User
{
    $user = User::factory()->specialist()->create();
    SpecialistProfile::factory()->for($user, 'user')->create();
    SpecialistService::factory()->for($user, 'user')->create([
        'category_id' => leafCategory()->id,
    ]);

    if ($responses > 0) {
        CreatesMasters::giveResponses($user, $responses);
    }

    return $user;
}

function publishOrder(User $client): Order
{
    $response = test()->actingAs($client, 'sanctum')
        ->postJson('/api/v1/orders', [
            'category_id' => leafCategory()->id,
            'city_id' => City::query()->firstOrFail()->id,
            'title' => 'Починить кран на кухне',
            'description' => 'Течёт смеситель, нужна замена картриджа',
            'urgency' => 'flexible',
        ]);

    $response->assertCreated();

    return Order::query()->findOrFail($response->json('data.id'));
}

it('registers a user via OTP', function (): void {
    $phone = '+992900000001';

    $this->postJson('/api/v1/auth/send-otp', ['phone' => $phone])->assertStatus(202);

    $verify = $this->postJson('/api/v1/auth/verify-otp', ['phone' => $phone, 'code' => '1111']);
    $verify->assertOk()->assertJsonPath('data.is_new_user', true);

    $token = $verify->json('data.token');
    $userId = $verify->json('data.user.id');

    $this->withHeader('Authorization', 'Bearer '.$token)
        ->getJson('/api/v1/auth/me')
        ->assertOk()
        ->assertJsonPath('data.id', $userId);
});

it('activates specialist role with a profile that waits for approval', function (): void {
    $user = User::factory()->create(['active_role' => 'client']);

    test()->actingAs($user, 'sanctum')
        ->patchJson('/api/v1/auth/role', ['active_role' => 'specialist'])
        ->assertOk()
        ->assertJsonPath('data.is_specialist_activated', true);

    expect(SpecialistProfile::query()->findOrFail($user->id)->approvalStatus())->toBe('pending');
    test()->getJson("/api/v1/specialists/{$user->id}")->assertNotFound();
});

it('runs the full flow from a bid to a review', function (): void {
    $client = User::factory()->create();
    $specialist = makeSpecialist();
    $order = publishOrder($client);

    test()->actingAs($specialist, 'sanctum')
        ->postJson("/api/v1/orders/{$order->id}/bids", [
            'message' => 'Приеду через час',
            'proposed_price_tjs' => '80.00',
        ])
        ->assertSuccessful();

    $bid = OrderBid::query()->where('order_id', $order->id)->firstOrFail();

    expect(CreatesMasters::responsesLeft($specialist))->toBe(9)
        ->and(Chat::query()->where('order_id', $order->id)->where('specialist_id', $specialist->id)->exists())->toBeTrue()
        ->and($order->fresh()->bids_count)->toBe(1);

    test()->actingAs($client, 'sanctum')
        ->postJson("/api/v1/orders/{$order->id}/choose", ['bid_id' => $bid->id])
        ->assertSuccessful();

    expect($order->fresh()->status)->toBe(OrderStatus::InProgress)
        ->and($bid->fresh()->status)->toBe(BidStatus::Accepted);

    test()->actingAs($client, 'sanctum')
        ->postJson("/api/v1/orders/{$order->id}/complete", ['rating' => 5])
        ->assertOk();

    expect($order->fresh()->status)->toBe(OrderStatus::Completed)
        ->and(SpecialistProfile::query()->findOrFail($specialist->id)->rating_avg)->toBe('5.00')
        ->and(CreatesMasters::responsesLeft($specialist))->toBe(9);
});

it('returns 402 and creates nothing when no responses are left', function (): void {
    $client = User::factory()->create();
    $specialist = makeSpecialist(0);
    $order = publishOrder($client);

    test()->actingAs($specialist, 'sanctum')
        ->postJson("/api/v1/orders/{$order->id}/bids", ['message' => 'Готов'])
        ->assertStatus(402);

    expect(OrderBid::query()->where('order_id', $order->id)->count())->toBe(0)
        ->and(ResponseEntry::query()->where('user_id', $specialist->id)->count())->toBe(0);
});

it('recalculates specialist rating from real reviews', function (): void {
    $specialist = makeSpecialist();
    $client = User::factory()->create();

    $orderA = Order::factory()->for($client, 'client')->create([
        'category_id' => leafCategory()->id,
        'status' => 'completed',
        'chosen_specialist_id' => $specialist->id,
    ]);
    $orderB = Order::factory()->for($client, 'client')->create([
        'category_id' => leafCategory()->id,
        'status' => 'completed',
        'chosen_specialist_id' => $specialist->id,
    ]);

    test()->actingAs($client, 'sanctum')
        ->postJson("/api/v1/orders/{$orderA->id}/reviews", ['rating' => 5, 'comment' => 'Отлично'])
        ->assertCreated();
    test()->actingAs($client, 'sanctum')
        ->postJson("/api/v1/orders/{$orderB->id}/reviews", ['rating' => 3])
        ->assertCreated();

    $profile = SpecialistProfile::query()->where('user_id', $specialist->id)->firstOrFail();
    expect($profile->reviews_count)->toBe(2);
    expect($profile->rating_avg)->toBe('4.00');
});

it('anonymizes account and deletes KYC photos through real listeners', function (): void {
    $specialist = makeSpecialist();
    $verification = PassportVerification::factory()->for($specialist, 'user')->create();
    Storage::disk('private_kyc')->put($verification->passport_front_s3_key, 'front');
    Storage::disk('private_kyc')->put($verification->passport_selfie_s3_key, 'selfie');
    $frontKey = $verification->passport_front_s3_key;

    test()->actingAs($specialist, 'sanctum')
        ->deleteJson('/api/v1/auth/account')
        ->assertNoContent();

    $fresh = $specialist->fresh();
    expect($fresh->phone)->toBeNull();
    expect($fresh->status)->toBe(UserStatus::Deleted);
    expect($fresh->trashed())->toBeTrue();

    $anonVerification = $verification->fresh();
    expect($anonVerification->passport_front_s3_key)->toBeNull();
    expect($anonVerification->passport_selfie_s3_key)->toBeNull();
    Storage::disk('private_kyc')->assertMissing($frontKey);
});
