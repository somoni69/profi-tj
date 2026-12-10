<?php

declare(strict_types=1);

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
use App\Modules\Specialist\Models\SpecialistService;
use App\Modules\Verification\Models\PassportVerification;
use Illuminate\Database\Eloquent\Factories\Factory;

/*
| Wave-1: все публичные PK — UUID версии 7 (time-ordered),
| никакого autoincrement (ROADMAP §1.2).
*/

it('generates uuid v7 primary keys', function (Factory $factory) {
    $model = $factory->create();

    expect($model->getKey())->toBeUuidV7()
        ->and($model->getIncrementing())->toBeFalse()
        ->and($model->getKeyType())->toBe('string');
})->with([
    User::factory(),
    City::factory(),
    District::factory(),
    Category::factory(),
    SpecialistService::factory(),
    SpecialistPortfolioItem::factory(),
    PassportVerification::factory(),
    WalletTransaction::factory(),
    PaymentInvoice::factory(),
    Order::factory(),
    OrderAttachment::factory(),
    OrderBid::factory(),
    Chat::factory(),
    ChatMessage::factory(),
    Review::factory(),
    Report::factory(),
]);

it('uses uuid v7 user_id keys for 1:1 tables', function () {
    $user = User::factory()->specialist()->create();

    $profile = $user->specialistProfile()->create([
        'bio' => 'Усто с опытом',
    ]);
    $wallet = Wallet::factory()->create(['user_id' => $user->id]);

    expect($user->id)->toBeUuidV7()
        ->and($profile->user_id)->toBe($user->id)
        ->and($wallet->user_id)->toBeUuidV7();
});

it('orders uuid v7 keys by creation time', function () {
    $first = User::factory()->create();
    $second = User::factory()->create();

    // UUID v7 лексикографически упорядочен по времени.
    expect(strcmp($first->id, $second->id))->toBeLessThanOrEqual(0);
});
