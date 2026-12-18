<?php

declare(strict_types=1);

use App\Modules\Auth\Models\User;
use App\Modules\Catalog\Models\Category;
use App\Modules\Catalog\Models\City;
use App\Modules\Orders\Jobs\MatchSpecialistsJob;
use App\Modules\Orders\Jobs\SendPushJob;
use App\Modules\Orders\Models\Order;
use App\Modules\Orders\Models\PushDelivery;
use App\Modules\Orders\Services\Push\PushDeliveryRegistry;
use App\Modules\Specialist\Models\SpecialistService;
use App\Support\Contracts\PushNotifierInterface;
use Illuminate\Database\UniqueConstraintViolationException;
use Tests\Feature\Specialist\Support\CreatesMasters;

/*
| Дедупликация push при ретрае джобы подбора мастеров.
| Реестр доставок push_deliveries: claim() захватывает доставку по ключу,
| markSent() закрывает её. Повторный запуск джобы не отправляет дубль.
*/

/**
 * Заглушка push-нотификатора: считает отправки, по требованию падает.
 */
function pushDeliveryFakeNotifier(): object
{
    return new class implements PushNotifierInterface
    {
        public int $sent = 0;

        public bool $fail = false;

        /** @var list<string> */
        public array $userIds = [];

        public function send(User $user, string $title, string $body, array $data = []): void
        {
            if ($this->fail) {
                throw new RuntimeException('push-доставка недоступна');
            }

            $this->sent++;
            $this->userIds[] = $user->id;
        }
    };
}

it('sends the push only once for the same dedupe key', function () {
    $fake = pushDeliveryFakeNotifier();
    $this->app->instance(PushNotifierInterface::class, $fake);

    $user = User::factory()->create();
    $key = 'order:order-1:order_published:user-1';

    SendPushJob::dispatchSync($user, 'Новый заказ', 'Текст', ['type' => 'order_published'], $key);
    SendPushJob::dispatchSync($user, 'Новый заказ', 'Текст', ['type' => 'order_published'], $key);

    expect($fake->sent)->toBe(1);

    $delivery = PushDelivery::query()->sole();
    expect($delivery->status)->toBe(PushDelivery::STATUS_SENT)
        ->and($delivery->attempts)->toBe(1)
        ->and($delivery->type)->toBe('order_published')
        ->and($delivery->user_id)->toBe($user->id)
        ->and($delivery->sent_at)->not->toBeNull();
});

it('does not duplicate the push to a master when the matching job is retried', function () {
    $fake = pushDeliveryFakeNotifier();
    $this->app->instance(PushNotifierInterface::class, $fake);

    $city = City::factory()->create(['name_ru' => 'Душанбе']);
    $category = Category::factory()->create([
        'parent_id' => null,
        'name_ru' => 'Ремонт техники',
        'name_tg' => 'Таъмири техника',
    ]);
    $order = Order::factory()->create([
        'client_id' => User::factory()->create()->id,
        'category_id' => $category->id,
        'city_id' => $city->id,
        'title' => 'Установить кондиционер',
        'budget_tjs' => '300.00',
    ]);

    $profile = CreatesMasters::make([], ['city_id' => $city->id, 'locale' => 'ru']);
    SpecialistService::factory()->create([
        'user_id' => $profile->user_id,
        'category_id' => $category->id,
    ]);

    (new MatchSpecialistsJob($order))->handle();
    (new MatchSpecialistsJob($order))->handle(); // ретрай джобы

    expect($fake->sent)->toBe(1)
        ->and($fake->userIds)->toBe([$profile->user_id]);

    $delivery = PushDelivery::query()->sole();
    expect($delivery->user_id)->toBe($profile->user_id)
        ->and($delivery->status)->toBe(PushDelivery::STATUS_SENT)
        ->and($delivery->type)->toBe('order_published');
});

it('keeps the delivery pending when the push fails and lets the retry through', function () {
    $fake = pushDeliveryFakeNotifier();
    $fake->fail = true;
    $this->app->instance(PushNotifierInterface::class, $fake);

    $user = User::factory()->create();
    $key = 'order:order-2:order_published:user-2';

    expect(fn () => SendPushJob::dispatchSync($user, 'Новый заказ', 'Текст', ['type' => 'order_published'], $key))
        ->toThrow(RuntimeException::class);

    // Доставка не подтверждена — ретрай джобы должен отправить push ещё раз.
    $delivery = PushDelivery::query()->sole();
    expect($delivery->status)->toBe(PushDelivery::STATUS_PENDING)
        ->and($delivery->attempts)->toBe(1)
        ->and($delivery->sent_at)->toBeNull();

    $fake->fail = false;
    SendPushJob::dispatchSync($user, 'Новый заказ', 'Текст', ['type' => 'order_published'], $key);

    $delivery = PushDelivery::query()->sole();
    expect($delivery->status)->toBe(PushDelivery::STATUS_SENT)
        ->and($delivery->attempts)->toBe(2)
        ->and($fake->sent)->toBe(1);
});

it('keeps one row per dedupe key and refuses a duplicate insert', function () {
    $registry = app(PushDeliveryRegistry::class);
    $user = User::factory()->create();

    expect($registry->claim('order:order-3:order_published:user-3', $user, 'order_published'))->toBeTrue();
    // Повторный захват того же ключа (гонка воркеров) — вторая строка не создаётся.
    expect($registry->claim('order:order-3:order_published:user-3', $user, 'order_published'))->toBeTrue();

    expect(PushDelivery::query()->count())->toBe(1)
        ->and(PushDelivery::query()->sole()->attempts)->toBe(2);

    // Другой мастер — другой ключ, отдельная строка.
    $other = User::factory()->create();
    expect($registry->claim('order:order-3:order_published:user-4', $other, 'order_published'))->toBeTrue();
    expect(PushDelivery::query()->count())->toBe(2);

    // Уникальный индекс держит: прямой повторный insert с тем же ключом падает.
    expect(fn () => PushDelivery::query()->create([
        'dedupe_key' => 'order:order-3:order_published:user-3',
        'user_id' => $user->id,
        'type' => 'order_published',
        'status' => PushDelivery::STATUS_PENDING,
        'attempts' => 1,
    ]))->toThrow(UniqueConstraintViolationException::class);
});

it('does not conflict different delivery types of the same user', function () {
    $registry = app(PushDeliveryRegistry::class);
    $user = User::factory()->create();

    expect($registry->claim('order:1:order_published', $user, 'order_published'))->toBeTrue();
    expect($registry->claim('bid:2:bid_received', $user, 'bid_received'))->toBeTrue();

    expect(PushDelivery::query()->count())->toBe(2)
        ->and(PushDelivery::query()->pluck('type')->all())
        ->toEqualCanonicalizing(['order_published', 'bid_received']);
});

it('prunes old deliveries and keeps fresh ones', function () {
    $user = User::factory()->create();

    $old = PushDelivery::query()->create([
        'dedupe_key' => 'order:order-5:order_published:user-5',
        'user_id' => $user->id,
        'type' => 'order_published',
        'status' => PushDelivery::STATUS_SENT,
        'attempts' => 1,
        'sent_at' => now(),
    ]);
    $old->forceFill(['created_at' => now()->subDays(40)])->save();

    $fresh = PushDelivery::query()->create([
        'dedupe_key' => 'order:order-5:order_published:user-6',
        'user_id' => $user->id,
        'type' => 'order_published',
        'status' => PushDelivery::STATUS_SENT,
        'attempts' => 1,
        'sent_at' => now(),
    ]);

    $this->artisan('push-deliveries:prune', ['--days' => 30])->assertSuccessful();

    expect(PushDelivery::query()->count())->toBe(1)
        ->and(PushDelivery::query()->sole()->id)->toBe($fresh->id);
});

it('prunes with the retention period from config', function () {
    config(['profi.push.delivery_retention_days' => 7]);

    $user = User::factory()->create();

    $old = PushDelivery::query()->create([
        'dedupe_key' => 'order:order-6:order_published:user-7',
        'user_id' => $user->id,
        'type' => 'order_published',
        'status' => PushDelivery::STATUS_SENT,
        'attempts' => 1,
        'sent_at' => now(),
    ]);
    $old->forceFill(['created_at' => now()->subDays(10)])->save();

    $fresh = PushDelivery::query()->create([
        'dedupe_key' => 'order:order-6:order_published:user-8',
        'user_id' => $user->id,
        'type' => 'order_published',
        'status' => PushDelivery::STATUS_SENT,
        'attempts' => 1,
        'sent_at' => now(),
    ]);

    $this->artisan('push-deliveries:prune')->assertSuccessful();

    expect(PushDelivery::query()->count())->toBe(1)
        ->and(PushDelivery::query()->sole()->id)->toBe($fresh->id);
});

it('falls back to 30 days when the retention period is not configured', function () {
    $push = config('profi.push', []);
    unset($push['delivery_retention_days']);
    config(['profi.push' => $push]);

    $user = User::factory()->create();

    $old = PushDelivery::query()->create([
        'dedupe_key' => 'order:order-7:order_published:user-9',
        'user_id' => $user->id,
        'type' => 'order_published',
        'status' => PushDelivery::STATUS_SENT,
        'attempts' => 1,
        'sent_at' => now(),
    ]);
    $old->forceFill(['created_at' => now()->subDays(31)])->save();

    $fresh = PushDelivery::query()->create([
        'dedupe_key' => 'order:order-7:order_published:user-10',
        'user_id' => $user->id,
        'type' => 'order_published',
        'status' => PushDelivery::STATUS_SENT,
        'attempts' => 1,
        'sent_at' => now(),
    ]);

    $this->artisan('push-deliveries:prune')->assertSuccessful();

    expect(PushDelivery::query()->count())->toBe(1)
        ->and(PushDelivery::query()->sole()->id)->toBe($fresh->id);
});
