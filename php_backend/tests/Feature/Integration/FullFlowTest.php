<?php

declare(strict_types=1);

use App\Enums\BidStatus;
use App\Enums\OrderStatus;
use App\Enums\UserStatus;
use App\Enums\WalletTransactionType;
use App\Modules\Auth\Models\User;
use App\Modules\Billing\Models\Wallet;
use App\Modules\Billing\Models\WalletTransaction;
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

beforeEach(function (): void {
    $this->seed(TajikistanCatalogSeeder::class);
    Storage::fake('public_media');
    Storage::fake('private_kyc');
});

function leafCategory(): Category
{
    return Category::query()->whereNotNull('parent_id')->orderBy('sort_order')->firstOrFail();
}

function makeSpecialist(string $bonus = '100.00', string $real = '0.00'): User
{
    $user = User::factory()->specialist()->create();
    SpecialistProfile::factory()->for($user, 'user')->create();
    Wallet::factory()->for($user, 'user')->create([
        'bonus_balance_tjs' => $bonus,
        'balance_tjs' => $real,
    ]);
    SpecialistService::factory()->for($user, 'user')->create([
        'category_id' => leafCategory()->id,
    ]);

    return $user;
}

function walletOf(User $user): Wallet
{
    return Wallet::query()->where('user_id', $user->id)->firstOrFail();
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

it('registers a user via OTP and creates a real wallet', function (): void {
    $phone = '+992900000001';

    $this->postJson('/api/v1/auth/send-otp', ['phone' => $phone])->assertStatus(202);

    $verify = $this->postJson('/api/v1/auth/verify-otp', ['phone' => $phone, 'code' => '1111']);
    $verify->assertOk()->assertJsonPath('data.is_new_user', true);

    $token = $verify->json('data.token');
    $userId = $verify->json('data.user.id');

    expect(Wallet::query()->where('user_id', $userId)->exists())->toBeTrue();

    $this->withHeader('Authorization', 'Bearer '.$token)
        ->getJson('/api/v1/auth/me')
        ->assertOk()
        ->assertJsonPath('data.id', $userId);
});

it('activates specialist role with real welcome bonus and profile listener', function (): void {
    $user = User::factory()->create(['active_role' => 'client']);
    Wallet::factory()->for($user, 'user')->create();

    test()->actingAs($user, 'sanctum')
        ->patchJson('/api/v1/auth/role', ['active_role' => 'specialist'])
        ->assertOk()
        ->assertJsonPath('data.is_specialist_activated', true);

    $wallet = walletOf($user);
    expect($wallet->bonus_balance_tjs)->toBe('100.00');
    expect(SpecialistProfile::query()->where('user_id', $user->id)->exists())->toBeTrue();
    expect(WalletTransaction::query()
        ->where('user_id', $user->id)
        ->where('type', WalletTransactionType::WelcomeBonus->value)
        ->exists())->toBeTrue();
});

it('runs the full bid flow with real ledger charge and chat opening', function (): void {
    $client = User::factory()->create();
    $specialist = makeSpecialist('100.00');
    $order = publishOrder($client);
    $leadPrice = (float) leafCategory()->lead_price_tjs;

    $bidResponse = test()->actingAs($specialist, 'sanctum')
        ->postJson("/api/v1/orders/{$order->id}/bids", [
            'message' => 'Приеду через час',
            'proposed_price_tjs' => '80.00',
        ]);
    $bidResponse->assertSuccessful();

    $bid = OrderBid::query()->where('order_id', $order->id)->firstOrFail();
    expect($bid->wallet_transaction_id)->not->toBeNull();
    expect($bid->paid_amount_tjs)->toBe(number_format($leadPrice, 2, '.', ''));

    $wallet = walletOf($specialist);
    expect($wallet->bonus_balance_tjs)->toBe(number_format(100 - $leadPrice, 2, '.', ''));

    expect(Chat::query()->where('order_id', $order->id)->where('specialist_id', $specialist->id)->exists())->toBeTrue();
    expect($order->fresh()->bids_count)->toBe(1);

    test()->actingAs($client, 'sanctum')
        ->postJson("/api/v1/orders/{$order->id}/choose", ['bid_id' => $bid->id])
        ->assertSuccessful();

    expect($order->fresh()->status)->toBe(OrderStatus::InProgress);
    expect($bid->fresh()->status)->toBe(BidStatus::Accepted);
});

it('returns 402 and creates nothing when balance is insufficient', function (): void {
    $client = User::factory()->create();
    $specialist = makeSpecialist('0.00', '0.00');
    $order = publishOrder($client);

    test()->actingAs($specialist, 'sanctum')
        ->postJson("/api/v1/orders/{$order->id}/bids", ['message' => 'Готов'])
        ->assertStatus(402);

    expect(OrderBid::query()->where('order_id', $order->id)->count())->toBe(0);
    expect(WalletTransaction::query()->where('user_id', $specialist->id)->count())->toBe(0);
});

it('records the FULL lead price on a mixed bonus+real charge and refunds it fully', function (): void {
    $client = User::factory()->create();
    $leadPrice = (float) leafCategory()->lead_price_tjs;
    // Бонуса не хватает: часть списания уйдёт с real-баланса (ДВЕ строки ledger).
    $specialist = makeSpecialist(number_format($leadPrice - 1, 2, '.', ''), '10.00');
    $order = publishOrder($client);

    test()->actingAs($specialist, 'sanctum')
        ->postJson("/api/v1/orders/{$order->id}/bids", ['message' => 'Приеду'])
        ->assertSuccessful();

    $bid = OrderBid::query()->where('order_id', $order->id)->firstOrFail();
    expect($bid->paid_amount_tjs)->toBe(number_format($leadPrice, 2, '.', ''));

    $charges = WalletTransaction::query()
        ->where('user_id', $specialist->id)
        ->where('type', WalletTransactionType::BidCharge->value)
        ->get();
    expect($charges)->toHaveCount(2)
        ->and($charges->sum(fn ($tx) => (float) $tx->amount_tjs))->toBe(-$leadPrice);

    // Отмена заказа возвращает ОБЕ части на свои балансы.
    test()->actingAs($client, 'sanctum')
        ->postJson("/api/v1/orders/{$order->id}/cancel")
        ->assertSuccessful();

    $wallet = walletOf($specialist);
    expect($wallet->bonus_balance_tjs)->toBe(number_format($leadPrice - 1, 2, '.', ''))
        ->and($wallet->balance_tjs)->toBe('10.00');
});

it('refunds a bid to the bonus balance when the client cancels', function (): void {
    $client = User::factory()->create();
    $specialist = makeSpecialist('100.00');
    $order = publishOrder($client);
    $leadPrice = (float) leafCategory()->lead_price_tjs;

    test()->actingAs($specialist, 'sanctum')
        ->postJson("/api/v1/orders/{$order->id}/bids", ['message' => 'Приеду'])
        ->assertSuccessful();

    expect(walletOf($specialist)->bonus_balance_tjs)
        ->toBe(number_format(100 - $leadPrice, 2, '.', ''));

    test()->actingAs($client, 'sanctum')
        ->postJson("/api/v1/orders/{$order->id}/cancel")
        ->assertSuccessful();

    expect(walletOf($specialist)->bonus_balance_tjs)->toBe('100.00');
    $bid = OrderBid::query()->where('order_id', $order->id)->firstOrFail();
    expect($bid->fresh()->status)->toBe(BidStatus::Refunded);
    expect(WalletTransaction::query()
        ->where('user_id', $specialist->id)
        ->where('type', WalletTransactionType::BidRefund->value)
        ->exists())->toBeTrue();
});

it('charges contact-open price once and marks the bid contacts_exchanged', function (): void {
    $client = User::factory()->create();
    $specialist = makeSpecialist('100.00');
    $order = publishOrder($client);
    $category = leafCategory();

    test()->actingAs($specialist, 'sanctum')
        ->postJson("/api/v1/orders/{$order->id}/bids", ['message' => 'Приеду'])
        ->assertSuccessful();

    $bid = OrderBid::query()->where('order_id', $order->id)->firstOrFail();
    $afterBid = (float) walletOf($specialist)->bonus_balance_tjs;
    $contactPrice = (float) $category->contact_open_price_tjs;

    test()->actingAs($client, 'sanctum')
        ->postJson("/api/v1/orders/{$order->id}/open-contact", ['bid_id' => $bid->id])
        ->assertSuccessful();

    expect($bid->fresh()->status)->toBe(BidStatus::ContactsExchanged);
    $afterContact = (float) walletOf($specialist)->bonus_balance_tjs;
    expect($afterBid - $afterContact)->toBe($contactPrice);

    // Повторное открытие не списывает дважды.
    test()->actingAs($client, 'sanctum')
        ->postJson("/api/v1/orders/{$order->id}/open-contact", ['bid_id' => $bid->id])
        ->assertSuccessful();

    expect((float) walletOf($specialist)->bonus_balance_tjs)->toBe($afterContact);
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