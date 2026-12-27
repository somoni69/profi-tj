<?php

declare(strict_types=1);

use App\Modules\Auth\Models\User;
use App\Modules\Auth\Services\AccountService;
use App\Modules\Notifications\Models\UserNotification;
use App\Support\Contracts\NotificationFeed;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;

/*
| Лента уведомлений: каждый видит только своё, чтение списка ничего не меняет.
*/

beforeEach(function (): void {
    $this->user = User::factory()->create();
    $this->stranger = User::factory()->create();
    $this->feed = app(NotificationFeed::class);

    $this->add = function (User $user, string $title = 'Заголовок'): UserNotification {
        $this->feed->record($user, 'bid_received', $title, 'Текст', ['order_id' => (string) Str::uuid7()]);

        return UserNotification::query()->where('user_id', $user->id)->orderByDesc('id')->firstOrFail();
    };
});

it('requires authorization', function (string $method, string $uri): void {
    $this->json($method, $uri)->assertUnauthorized();
})->with([
    ['GET', '/api/v1/notifications'],
    ['GET', '/api/v1/notifications/unread-count'],
    ['POST', '/api/v1/notifications/read'],
]);

it('lists only own notifications and marks nothing as read', function (): void {
    $own = ($this->add)($this->user, 'Моё');
    ($this->add)($this->stranger, 'Чужое');

    $this->actingAs($this->user, 'sanctum')
        ->getJson('/api/v1/notifications')
        ->assertOk()
        ->assertJsonCount(1, 'data')
        ->assertJsonPath('data.0.id', $own->id)
        ->assertJsonPath('data.0.title', 'Моё')
        ->assertJsonPath('data.0.data.order_id', $own->data['order_id'])
        ->assertJsonPath('data.0.read_at', null)
        ->assertJsonPath('meta.per_page', 20)
        ->assertJsonMissingPath('data.0.actor_id')
        ->assertJsonMissingPath('data.0.dedupe_key');

    expect($own->fresh()->read_at)->toBeNull();
});

it('shows the newest first and filters unread', function (): void {
    $old = ($this->add)($this->user, 'Старое');
    $old->forceFill(['created_at' => now()->subHour(), 'read_at' => now()])->save();
    $new = ($this->add)($this->user, 'Новое');

    $this->actingAs($this->user, 'sanctum');

    $this->getJson('/api/v1/notifications')
        ->assertJsonPath('data.0.id', $new->id)
        ->assertJsonPath('data.1.id', $old->id);

    $this->getJson('/api/v1/notifications?unread=1')
        ->assertJsonCount(1, 'data')
        ->assertJsonPath('data.0.id', $new->id);
});

it('marks chosen notifications and never touches someone else\'s', function (): void {
    $first = ($this->add)($this->user);
    $second = ($this->add)($this->user);
    $foreign = ($this->add)($this->stranger);

    $this->actingAs($this->user, 'sanctum');

    $this->postJson('/api/v1/notifications/read', ['ids' => [$first->id, $foreign->id]])
        ->assertOk()
        ->assertJsonPath('data.read', 1);

    $this->getJson('/api/v1/notifications/unread-count')->assertJsonPath('data.unread', 1);

    expect($second->fresh()->read_at)->toBeNull()
        ->and($foreign->fresh()->read_at)->toBeNull();

    $this->postJson('/api/v1/notifications/read')->assertJsonPath('data.read', 1);
    $this->getJson('/api/v1/notifications/unread-count')->assertJsonPath('data.unread', 0);

    expect($foreign->fresh()->read_at)->toBeNull();
});

it('rejects an empty or malformed list instead of marking everything', function (array $ids): void {
    ($this->add)($this->user);

    $this->actingAs($this->user, 'sanctum')
        ->postJson('/api/v1/notifications/read', ['ids' => $ids])
        ->assertStatus(422);

    expect(UserNotification::query()->whereNotNull('read_at')->count())->toBe(0);
})->with([
    'пустой' => [[]],
    'не uuid' => [['1']],
]);

it('records one entry per dedupe key and keeps the outer transaction alive', function (): void {
    DB::transaction(function (): void {
        $this->feed->record($this->user, 'topup_credited', 'A', 'B', dedupeKey: 'invoice:1:credited');
        $this->feed->record($this->user, 'topup_credited', 'A', 'B', dedupeKey: 'invoice:1:credited');
        $this->feed->record($this->user, 'topup_credited', 'C', 'D');
    });

    expect(UserNotification::query()->where('user_id', $this->user->id)->count())->toBe(2);
});

it('erases the feed and mentions of a deleted account', function (): void {
    ($this->add)($this->user);
    $kept = ($this->add)($this->stranger, 'Останется');
    $this->feed->record($this->stranger, 'bid_received', 'Новый отклик', 'Мастер Али откликнулся', actorId: $this->user->id);

    app(AccountService::class)->deleteAccount($this->user);

    expect(UserNotification::query()->pluck('id')->all())->toBe([$kept->id]);
});

it('prunes entries older than the retention period', function (): void {
    $old = ($this->add)($this->user);
    $old->forceFill(['created_at' => now()->subDays(91)])->save();
    $fresh = ($this->add)($this->user);

    $this->artisan('notifications:prune')->assertSuccessful();

    expect(UserNotification::query()->pluck('id')->all())->toBe([$fresh->id]);
});
