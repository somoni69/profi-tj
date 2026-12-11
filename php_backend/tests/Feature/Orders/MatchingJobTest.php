<?php

declare(strict_types=1);

use App\Enums\OrderStatus;
use App\Modules\Auth\Models\User;
use App\Modules\Catalog\Models\Category;
use App\Modules\Catalog\Models\City;
use App\Modules\Orders\Jobs\MatchSpecialistsJob;
use App\Modules\Orders\Jobs\SendPushJob;
use App\Modules\Orders\Models\Order;
use App\Modules\Specialist\Models\SpecialistProfile;
use App\Modules\Specialist\Models\SpecialistService;
use Illuminate\Support\Facades\Queue;
use Tests\Feature\Specialist\Support\CreatesMasters;

/*
| MatchSpecialistsJob: активные мастера по категории (или родительской),
| городу и гео-радиусу → SendPushJob каждому (локаль ru/tg).
*/

beforeEach(function () {
    Queue::fake();

    $this->city = City::factory()->create(['name_ru' => 'Душанбе']);
    $this->root = Category::factory()->create(['parent_id' => null, 'name_ru' => 'Ремонт техники', 'name_tg' => 'Таъмири техника']);
    $this->leaf = Category::factory()->create(['parent_id' => $this->root->id, 'name_ru' => 'Кондиционеры', 'name_tg' => 'Кондитсионерҳо']);

    $this->client = User::factory()->create();
    $this->order = Order::factory()->create([
        'client_id' => $this->client->id,
        'category_id' => $this->leaf->id,
        'city_id' => $this->city->id,
        'title' => 'Установить кондиционер',
        'budget_tjs' => '300.00',
        'location_latitude' => 38.5598,
        'location_longitude' => 68.7870,
    ]);
});

it('pushes matching masters in the city within radius with ru locale', function () {
    $nearProfile = CreatesMasters::make(
        ['base_latitude' => 38.5600, 'base_longitude' => 68.7900],
        ['city_id' => $this->city->id, 'locale' => 'ru'],
    );
    SpecialistService::factory()->create(['user_id' => $nearProfile->user_id, 'category_id' => $this->leaf->id]);

    (new MatchSpecialistsJob($this->order))->handle();

    Queue::assertPushed(SendPushJob::class, function (SendPushJob $job) use ($nearProfile): bool {
        return $job->user->id === $nearProfile->user_id
            && $job->title === 'Новый заказ'
            && str_contains($job->body, 'Кондиционеры')
            && str_contains($job->body, 'Установить кондиционер')
            && str_contains($job->body, 'бюджет 300.00 сомони')
            && $job->data['order_id'] === $this->order->id;
    });
});

it('uses tg locale for tajik-speaking masters', function () {
    $tgProfile = CreatesMasters::make(
        ['base_latitude' => 38.5600, 'base_longitude' => 68.7900],
        ['city_id' => $this->city->id, 'locale' => 'tg'],
    );
    SpecialistService::factory()->create(['user_id' => $tgProfile->user_id, 'category_id' => $this->leaf->id]);

    (new MatchSpecialistsJob($this->order))->handle();

    Queue::assertPushed(SendPushJob::class, function (SendPushJob $job) use ($tgProfile): bool {
        return $job->user->id === $tgProfile->user_id
            && $job->title === 'Фармоиши нав'
            && str_contains($job->body, 'Кондитсионерҳо')
            && str_contains($job->body, 'буҷет 300.00 сомонӣ');
    });
});

it('matches masters serving the parent category', function () {
    $rootMaster = CreatesMasters::make(
        ['base_latitude' => 38.5600, 'base_longitude' => 68.7900],
        ['city_id' => $this->city->id],
    );
    SpecialistService::factory()->create(['user_id' => $rootMaster->user_id, 'category_id' => $this->root->id]);

    (new MatchSpecialistsJob($this->order))->handle();

    Queue::assertPushed(SendPushJob::class, fn (SendPushJob $job): bool => $job->user->id === $rootMaster->user_id);
});

it('skips far, unavailable, non-activated, foreign-city and wrong-category masters', function () {
    $far = CreatesMasters::make(
        ['base_latitude' => 40.2826, 'base_longitude' => 69.6222], // Худжанд, ~205 км
        ['city_id' => $this->city->id],
    );
    SpecialistService::factory()->create(['user_id' => $far->user_id, 'category_id' => $this->leaf->id]);

    $unavailable = CreatesMasters::make(['is_available' => false], ['city_id' => $this->city->id]);
    SpecialistService::factory()->create(['user_id' => $unavailable->user_id, 'category_id' => $this->leaf->id]);

    $notActivated = CreatesMasters::make([], ['city_id' => $this->city->id, 'is_specialist_activated' => false]);
    SpecialistService::factory()->create(['user_id' => $notActivated->user_id, 'category_id' => $this->leaf->id]);

    $otherCity = City::factory()->create();
    $foreignCity = CreatesMasters::make([], ['city_id' => $otherCity->id]);
    SpecialistService::factory()->create(['user_id' => $foreignCity->user_id, 'category_id' => $this->leaf->id]);

    $wrongCategory = CreatesMasters::make([], ['city_id' => $this->city->id]);
    SpecialistService::factory()->create(['user_id' => $wrongCategory->user_id, 'category_id' => Category::factory()->create()->id]);

    (new MatchSpecialistsJob($this->order))->handle();

    Queue::assertNotPushed(SendPushJob::class);
});

it('includes city masters without base coordinates', function () {
    // Расстояние неизвестно — подбор идёт по городу (прежняя семантика).
    $noCoords = CreatesMasters::make([], ['city_id' => $this->city->id]);
    SpecialistService::factory()->create(['user_id' => $noCoords->user_id, 'category_id' => $this->leaf->id]);

    (new MatchSpecialistsJob($this->order))->handle();

    Queue::assertPushed(SendPushJob::class, fn (SendPushJob $job): bool => $job->user->id === $noCoords->user_id);
});

it('matches all city masters when order has no coordinates', function () {
    $this->order->forceFill(['location_latitude' => null, 'location_longitude' => null])->save();

    $farButSameCity = CreatesMasters::make(
        ['base_latitude' => 39.5, 'base_longitude' => 69.5],
        ['city_id' => $this->city->id],
    );
    SpecialistService::factory()->create(['user_id' => $farButSameCity->user_id, 'category_id' => $this->leaf->id]);

    (new MatchSpecialistsJob($this->order))->handle();

    Queue::assertPushed(SendPushJob::class, fn (SendPushJob $job): bool => $job->user->id === $farButSameCity->user_id);
});

it('does not push the client himself or for non-published orders', function () {
    // Клиент сам является мастером с услугой в этой категории.
    $this->client->forceFill(['is_specialist_activated' => true, 'city_id' => $this->city->id])->save();
    SpecialistProfile::factory()->create(['user_id' => $this->client->id]);
    SpecialistService::factory()->create(['user_id' => $this->client->id, 'category_id' => $this->leaf->id]);

    (new MatchSpecialistsJob($this->order))->handle();
    Queue::assertNotPushed(SendPushJob::class);

    // Отменённый заказ не матчится.
    $this->order->forceFill(['status' => OrderStatus::Cancelled])->save();
    $master = CreatesMasters::make([], ['city_id' => $this->city->id]);
    SpecialistService::factory()->create(['user_id' => $master->user_id, 'category_id' => $this->leaf->id]);

    (new MatchSpecialistsJob($this->order))->handle();
    Queue::assertNotPushed(SendPushJob::class);
});

it('renders negotiable budget text when budget is null', function () {
    $this->order->forceFill(['budget_tjs' => null])->save();

    $master = CreatesMasters::make(
        ['base_latitude' => 38.5600, 'base_longitude' => 68.7900],
        ['city_id' => $this->city->id],
    );
    SpecialistService::factory()->create(['user_id' => $master->user_id, 'category_id' => $this->leaf->id]);

    (new MatchSpecialistsJob($this->order))->handle();

    Queue::assertPushed(SendPushJob::class, fn (SendPushJob $job): bool => str_contains($job->body, 'бюджет договорной'));
});
