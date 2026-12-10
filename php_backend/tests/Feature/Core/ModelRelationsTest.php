<?php

declare(strict_types=1);

use App\Enums\BidStatus;
use App\Enums\OrderStatus;
use App\Enums\OrderUrgency;
use App\Enums\PriceUnit;
use App\Enums\UserRole;
use App\Enums\VerificationStatus;
use App\Enums\WalletTransactionType;
use App\Modules\Auth\Models\User;
use App\Modules\Billing\Models\PaymentInvoice;
use App\Modules\Billing\Models\Wallet;
use App\Modules\Billing\Models\WalletTransaction;
use App\Modules\Catalog\Models\Category;
use App\Modules\Catalog\Models\City;
use App\Modules\Catalog\Models\District;
use App\Modules\Chat\Models\Chat;
use App\Modules\Chat\Models\ChatMessage;
use App\Modules\Orders\Models\Order;
use App\Modules\Orders\Models\OrderAttachment;
use App\Modules\Orders\Models\OrderBid;
use App\Modules\Reviews\Models\Report;
use App\Modules\Reviews\Models\Review;
use App\Modules\Specialist\Models\SpecialistPortfolioItem;
use App\Modules\Specialist\Models\SpecialistProfile;
use App\Modules\Specialist\Models\SpecialistService;
use App\Modules\Verification\Models\PassportVerification;

/*
| Wave-1: ключевые relations и casts моделей ядра.
*/

it('wires catalog relations', function () {
    $city = City::factory()->create();
    $district = District::factory()->create(['city_id' => $city->id]);
    $root = Category::factory()->create();
    $child = Category::factory()->create(['parent_id' => $root->id]);

    expect($district->city->is($city))->toBeTrue()
        ->and($city->districts->contains($district))->toBeTrue()
        ->and($child->parent->is($root))->toBeTrue()
        ->and($root->children->contains($child))->toBeTrue();
});

it('wires user profile, wallet and verification relations', function () {
    $city = City::factory()->create();
    $specialist = User::factory()->specialist()->create(['city_id' => $city->id]);
    $profile = SpecialistProfile::factory()->create(['user_id' => $specialist->id]);
    $wallet = Wallet::factory()->create(['user_id' => $specialist->id, 'bonus_balance_tjs' => '100.00']);
    $verification = PassportVerification::factory()->create(['user_id' => $specialist->id]);

    expect($specialist->city->is($city))->toBeTrue()
        ->and($specialist->specialistProfile->is($profile))->toBeTrue()
        ->and($profile->user->is($specialist))->toBeTrue()
        ->and($wallet->user->is($specialist))->toBeTrue()
        ->and($verification->user->is($specialist))->toBeTrue()
        ->and($specialist->active_role)->toBe(UserRole::Specialist)
        ->and($verification->status)->toBe(VerificationStatus::Pending);
});

it('wires specialist services and portfolio', function () {
    $specialist = User::factory()->specialist()->create();
    $category = Category::factory()->create();
    $service = SpecialistService::factory()->create([
        'user_id' => $specialist->id,
        'category_id' => $category->id,
    ]);
    $portfolio = SpecialistPortfolioItem::factory()->create(['user_id' => $specialist->id]);

    expect($service->user->is($specialist))->toBeTrue()
        ->and($service->category->is($category))->toBeTrue()
        ->and($service->price_unit)->toBe(PriceUnit::Project)
        ->and($portfolio->user->is($specialist))->toBeTrue();
});

it('wires order graph: client, category, city, district, attachments, bids', function () {
    $client = User::factory()->create();
    $specialist = User::factory()->specialist()->create();
    $city = City::factory()->create();
    $district = District::factory()->create(['city_id' => $city->id]);
    $category = Category::factory()->create();

    $order = Order::factory()->create([
        'client_id' => $client->id,
        'category_id' => $category->id,
        'city_id' => $city->id,
        'district_id' => $district->id,
    ]);
    $attachment = OrderAttachment::factory()->create(['order_id' => $order->id]);

    $tx = WalletTransaction::factory()->create([
        'user_id' => $specialist->id,
        'type' => 'bid_charge',
        'amount_tjs' => '-5.00',
        'balance_type' => 'bonus',
        'balance_after_tjs' => '95.00',
    ]);
    $bid = OrderBid::factory()->create([
        'order_id' => $order->id,
        'specialist_id' => $specialist->id,
        'wallet_transaction_id' => $tx->id,
    ]);

    expect($order->client->is($client))->toBeTrue()
        ->and($order->category->is($category))->toBeTrue()
        ->and($order->city->is($city))->toBeTrue()
        ->and($order->district->is($district))->toBeTrue()
        ->and($order->attachments->contains($attachment))->toBeTrue()
        ->and($order->bids->contains($bid))->toBeTrue()
        ->and($client->orders->contains($order))->toBeTrue()
        ->and($specialist->bids->contains($bid))->toBeTrue()
        ->and($bid->order->is($order))->toBeTrue()
        ->and($bid->specialist->is($specialist))->toBeTrue()
        ->and($bid->walletTransaction->is($tx))->toBeTrue()
        ->and($order->status)->toBe(OrderStatus::Published)
        ->and($order->urgency)->toBe(OrderUrgency::Flexible)
        ->and($bid->status)->toBe(BidStatus::Sent)
        ->and($tx->type)->toBe(WalletTransactionType::BidCharge);
});

it('casts money as decimal strings', function () {
    $order = Order::factory()->create(['budget_tjs' => '100.00']);
    $bid = OrderBid::factory()->create(['order_id' => $order->id, 'paid_amount_tjs' => '5.00']);
    $wallet = Wallet::factory()->create(['balance_tjs' => '10.50']);

    expect($order->budget_tjs)->toBe('100.00')
        ->and($bid->paid_amount_tjs)->toBe('5.00')
        ->and($wallet->balance_tjs)->toBe('10.50');
});

it('wires chat and messages', function () {
    $order = Order::factory()->create();
    $chat = Chat::factory()->create([
        'order_id' => $order->id,
        'client_id' => $order->client_id,
    ]);
    $message = ChatMessage::factory()->create([
        'chat_id' => $chat->id,
        'sender_id' => $order->client_id,
    ]);

    expect($chat->order->is($order))->toBeTrue()
        ->and($chat->client->is($order->client))->toBeTrue()
        ->and($chat->messages->contains($message))->toBeTrue()
        ->and($chat->lastMessage->is($message))->toBeTrue()
        ->and($message->chat->is($chat))->toBeTrue()
        ->and($message->sender->is($order->client))->toBeTrue()
        ->and($message->created_at)->not->toBeNull();
});

it('wires review and report', function () {
    $order = Order::factory()->create();
    $review = Review::factory()->create([
        'order_id' => $order->id,
        'client_id' => $order->client_id,
    ]);
    $report = Report::factory()->create([
        'reportable_type' => 'order',
        'reportable_id' => $order->id,
    ]);

    expect($review->order->is($order))->toBeTrue()
        ->and($order->review->is($review))->toBeTrue()
        ->and($review->client->is($order->client))->toBeTrue()
        ->and($report->reporter)->toBeInstanceOf(User::class)
        ->and($report->reportable->is($order))->toBeTrue();
});

it('wires payment invoice to user', function () {
    $invoice = PaymentInvoice::factory()->create();

    expect($invoice->user)->toBeInstanceOf(User::class)
        ->and($invoice->amount_tjs)->toBe('50.00');
});
