<?php

declare(strict_types=1);

use App\Modules\Catalog\Models\Category;
use App\Modules\Catalog\Models\City;
use App\Modules\Reviews\Models\Review;
use App\Modules\Specialist\Models\SpecialistPortfolioItem;
use App\Modules\Specialist\Models\SpecialistService;
use Illuminate\Support\Facades\Storage;
use Tests\Feature\Specialist\Support\CreatesMasters;

/*
| Публичный профиль мастера: услуги, портфолио (public_media url), последние отзывы.
*/

it('shows a public specialist profile with services, portfolio and reviews', function () {
    Storage::fake('public_media');

    $city = City::factory()->create(['name_ru' => 'Душанбе']);
    $profile = CreatesMasters::make(
        ['bio' => 'Мастер на все руки', 'is_verified_passport' => true],
        ['city_id' => $city->id, 'name' => 'Усто Фарид'],
    );

    $category = Category::factory()->create();
    $service = SpecialistService::factory()->create([
        'user_id' => $profile->user_id,
        'category_id' => $category->id,
        'price_from_tjs' => '70.00',
        'price_unit' => 'hour',
        'comment' => 'Выезд по городу',
    ]);

    $item = SpecialistPortfolioItem::factory()->create([
        'user_id' => $profile->user_id,
        's3_key' => 'portfolio/test-work.jpg',
    ]);

    $review = Review::factory()->create([
        'specialist_id' => $profile->user_id,
        'rating' => 5,
        'comment' => 'Отличный мастер!',
    ]);

    $response = $this->getJson('/api/v1/specialists/'.$profile->user_id);

    $response->assertOk()
        ->assertJsonPath('data.id', $profile->user_id)
        ->assertJsonPath('data.name', 'Усто Фарид')
        ->assertJsonPath('data.is_verified_passport', true)
        ->assertJsonPath('data.city.name_ru', 'Душанбе')
        ->assertJsonPath('data.services.0.id', $service->id)
        ->assertJsonPath('data.services.0.price_from_tjs', '70.00')
        ->assertJsonPath('data.services.0.price_unit', 'hour')
        ->assertJsonPath('data.services.0.comment', 'Выезд по городу')
        ->assertJsonPath('data.portfolio.0.id', $item->id)
        ->assertJsonPath('data.portfolio.0.url', Storage::disk('public_media')->url('portfolio/test-work.jpg'))
        ->assertJsonPath('data.reviews.0.id', $review->id)
        ->assertJsonPath('data.reviews.0.rating', 5)
        ->assertJsonPath('data.reviews.0.comment', 'Отличный мастер!')
        ->assertJsonPath('data.reviews.0.client_name', $review->client->name);

    expect($response->json('data'))->not->toHaveKey('base_latitude')
        ->and($response->json('data'))->not->toHaveKey('base_longitude');
});

it('shows base coordinates to the owner with a real token', function () {
    $profile = CreatesMasters::make([
        'base_latitude' => '38.5600000',
        'base_longitude' => '68.7900000',
    ]);

    $owner = $profile->user;
    $token = $owner->createToken('test')->plainTextToken;

    $response = $this->withHeaders(['Authorization' => 'Bearer '.$token])
        ->getJson('/api/v1/specialists/'.$profile->user_id)
        ->assertOk();

    expect($response->json('data'))->toHaveKey('base_latitude')
        ->and($response->json('data'))->toHaveKey('base_longitude')
        ->and($response->json('data.base_latitude'))->toBe(38.56)
        ->and($response->json('data.base_longitude'))->toBe(68.79);
});

it('returns 404 for unknown or non-activated specialists', function () {
    $this->getJson('/api/v1/specialists/'.str()->uuid7())->assertNotFound();

    $inactive = CreatesMasters::make([], ['is_specialist_activated' => false]);
    $this->getJson('/api/v1/specialists/'.$inactive->user_id)->assertNotFound();
});

it('shows only latest 10 reviews', function () {
    $profile = CreatesMasters::make();

    for ($i = 0; $i < 12; $i++) {
        Review::factory()->create(['specialist_id' => $profile->user_id]);
    }

    $this->getJson('/api/v1/specialists/'.$profile->user_id)
        ->assertOk()
        ->assertJsonCount(10, 'data.reviews');
});
