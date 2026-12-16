<?php

declare(strict_types=1);

use App\Enums\OrderStatus;
use App\Modules\Auth\Events\AccountDeleted;
use App\Modules\Auth\Models\User;
use App\Modules\Chat\Models\Chat;
use App\Modules\Chat\Models\ChatMessage;
use App\Modules\Orders\Models\Order;
use App\Modules\Orders\Models\OrderAttachment;
use App\Modules\Specialist\Models\SpecialistPortfolioItem;
use App\Modules\Specialist\Models\SpecialistService;
use Illuminate\Support\Facades\Event;
use Illuminate\Support\Facades\Storage;
use Laravel\Sanctum\Sanctum;
use Tests\Feature\Specialist\Support\CreatesMasters;

/*
| B-L8: идемпотентность удаления аккаунта. Listener'ы синхронные: повторное
| удаление (или повторный AccountDeleted) — безопасный no-op: ничего не падает
| и ничего не теряется. Модули Orders, Chat, Specialist.
*/

beforeEach(function () {
    Storage::fake('public_media');
});

it('keeps a repeated AccountDeleted a no-op for orders and chats', function () {
    $client = User::factory()->create();

    $order = Order::factory()->create([
        'client_id' => $client->id,
        'title' => 'Починить кран',
        'description' => 'Течёт смеситель',
        'address_text' => 'ул. Айни 1',
    ]);
    $attachment = OrderAttachment::factory()->for($order)->create(['s3_key' => 'orders/photo.jpg']);
    Storage::disk('public_media')->put('orders/photo.jpg', 'fake-image-bytes');

    $master = CreatesMasters::make();
    $masterBio = $master->fresh()->bio;

    $chat = Chat::factory()->create([
        'client_id' => $client->id,
        'specialist_id' => $master->user_id,
    ]);
    $message = ChatMessage::factory()->for($chat)->create([
        'sender_id' => $client->id,
        'body' => 'Мой номер +992900000000',
    ]);

    Sanctum::actingAs($client);

    $this->deleteJson('/api/v1/auth/account')->assertNoContent();

    // Первое удаление: обезличивание.
    expect($order->fresh()->address_text)->toBeNull()
        ->and($order->fresh()->status)->toBe(OrderStatus::Cancelled)
        ->and($message->fresh()->body)->toBe('[сообщение удалено]')
        ->and(OrderAttachment::query()->whereKey($attachment->id)->count())->toBe(0);

    // Повторное событие удаления — идемпотентный no-op.
    AccountDeleted::dispatch(User::withTrashed()->findOrFail($client->id));

    $freshOrder = $order->fresh();

    expect($freshOrder->address_text)->toBeNull()
        ->and($freshOrder->status)->toBe(OrderStatus::Cancelled)
        ->and($freshOrder->title)->toBe('Починить кран')
        ->and($freshOrder->description)->toBe('Течёт смеситель')
        ->and($message->fresh()->body)->toBe('[сообщение удалено]')
        ->and(OrderAttachment::query()->whereKey($attachment->id)->count())->toBe(0);

    // Данные другого мастера не тронуты.
    expect($master->fresh()->bio)->toBe($masterBio);
});

it('keeps a repeated AccountDeleted a no-op for the specialist profile', function () {
    $master = CreatesMasters::make(['bio' => 'Мастер на все руки']);
    $service = SpecialistService::factory()->create(['user_id' => $master->user_id]);
    $item = SpecialistPortfolioItem::factory()->create([
        'user_id' => $master->user_id,
        's3_key' => 'portfolio/photo.jpg',
    ]);
    Storage::disk('public_media')->put('portfolio/photo.jpg', 'fake-image-bytes');

    Sanctum::actingAs($master->user);

    $this->deleteJson('/api/v1/auth/account')->assertNoContent();

    // Первое удаление: услуги и фото мастера обезличены.
    expect(SpecialistService::query()->where('user_id', $master->user_id)->count())->toBe(0)
        ->and(SpecialistPortfolioItem::query()->where('user_id', $master->user_id)->count())->toBe(0)
        ->and($master->fresh()->bio)->toBeNull();

    // Повторное событие удаления — идемпотентный no-op.
    AccountDeleted::dispatch(User::withTrashed()->findOrFail($master->user_id));

    $this->assertDatabaseMissing('specialist_services', ['id' => $service->id]);
    $this->assertDatabaseMissing('specialist_portfolio', ['id' => $item->id]);

    expect(SpecialistService::query()->where('user_id', $master->user_id)->count())->toBe(0)
        ->and(SpecialistPortfolioItem::query()->where('user_id', $master->user_id)->count())->toBe(0)
        ->and($master->fresh()->bio)->toBeNull()
        ->and($master->fresh()->rating_avg)->not->toBeNull();
});

it('does not fail on a repeated DELETE /auth/account and keeps the data anonymized', function () {
    $client = User::factory()->create();
    $order = Order::factory()->create([
        'client_id' => $client->id,
        'address_text' => 'ул. Айни 1',
    ]);

    Sanctum::actingAs($client);

    $this->deleteJson('/api/v1/auth/account')->assertNoContent();

    $repeat = $this->deleteJson('/api/v1/auth/account');

    // Повторный запрос не должен падать в 5xx и не должен терять данные.
    // Сейчас ядро (EnsureUserIsActive) режет запрос удалённого аккаунта:
    // 403 при actingAs, 401 при реальном токене (токены отозваны).
    // На уровне модулей повтор — no-op: обезличивание не дублируется.
    expect($repeat->status())->toBeGreaterThanOrEqual(400)
        ->and($repeat->status())->toBeLessThan(500)
        ->and($order->fresh()->address_text)->toBeNull()
        ->and($order->fresh()->title)->not->toBeNull()
        ->and(User::withTrashed()->findOrFail($client->id)->trashed())->toBeTrue();
});

it('dispatches AccountDeleted only once when the deletion is repeated', function () {
    // Проверка на ту же находку, что и в модуле Auth: повторное удаление
    // аккаунта не должно слать второе событие обезличивания.
    Event::fake([AccountDeleted::class]);

    $client = User::factory()->create();

    Sanctum::actingAs($client);

    $this->deleteJson('/api/v1/auth/account')->assertNoContent();
    $this->deleteJson('/api/v1/auth/account');

    Event::assertDispatchedTimes(AccountDeleted::class, 1);
});

it('keeps the data of other users intact when the deletion is repeated', function () {
    $client = User::factory()->create();
    $other = User::factory()->create();

    $ownOrder = Order::factory()->create([
        'client_id' => $client->id,
        'address_text' => 'ул. Айни 1',
    ]);
    $otherOrder = Order::factory()->create([
        'client_id' => $other->id,
        'address_text' => 'пр. Рустави 5',
    ]);

    Sanctum::actingAs($client);

    $this->deleteJson('/api/v1/auth/account')->assertNoContent();
    AccountDeleted::dispatch(User::withTrashed()->findOrFail($client->id));

    expect($ownOrder->fresh()->address_text)->toBeNull()
        ->and($otherOrder->fresh()->address_text)->toBe('пр. Рустави 5');
});
