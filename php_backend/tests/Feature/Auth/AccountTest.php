<?php

declare(strict_types=1);

use App\Modules\Auth\Events\AccountDeleted;
use App\Modules\Auth\Events\SpecialistActivated;
use App\Modules\Auth\Models\User;
use App\Modules\Auth\Services\AccountService;
use App\Modules\Billing\Models\Wallet;
use App\Modules\Billing\Models\WalletTransaction;
use Illuminate\Support\Facades\Event;
use Tests\Feature\Auth\Support\FakeWalletService;

/**
 * Авторизация реальным Sanctum-токеном (не actingAs — нужен currentAccessToken).
 *
 * @return array{0: User, 1: string}
 */
function authUser(array $attributes = []): array
{
    $user = User::factory()->create($attributes);
    $token = $user->createToken('api')->plainTextToken;

    return [$user, $token];
}

function bearer(string $token): array
{
    return ['Authorization' => 'Bearer '.$token];
}

it('GET /auth/me требует авторизацию', function () {
    $this->getJson('/api/v1/auth/me')->assertStatus(401);
});

it('GET /auth/me возвращает UserResource', function () {
    [$user, $token] = authUser();

    $this->getJson('/api/v1/auth/me', bearer($token))
        ->assertOk()
        ->assertJsonStructure(['data' => ['id', 'phone', 'name', 'avatar_url', 'city_id', 'active_role', 'is_specialist_activated', 'locale', 'status', 'created_at']])
        ->assertJsonPath('data.id', $user->id)
        ->assertJsonPath('data.phone', $user->phone)
        ->assertJsonPath('data.active_role', 'client');
});

it('PATCH /auth/fcm-token сохраняет токен (204)', function () {
    [$user, $token] = authUser();

    $this->patchJson('/api/v1/auth/fcm-token', ['fcm_token' => 'fcm-token-abc'], bearer($token))
        ->assertNoContent();

    expect($user->fresh()->fcm_token)->toBe('fcm-token-abc');

    $this->patchJson('/api/v1/auth/fcm-token', [], bearer($token))
        ->assertStatus(422)
        ->assertJsonValidationErrors('fcm_token');
});

it('PATCH /auth/fcm-token с null очищает токен (logout клиента)', function () {
    [$user, $token] = authUser();
    $user->update(['fcm_token' => 'fcm-token-abc']);

    $this->patchJson('/api/v1/auth/fcm-token', ['fcm_token' => null], bearer($token))
        ->assertNoContent();

    expect($user->fresh()->fcm_token)->toBeNull();
});

it('POST /auth/logout удаляет текущий токен (204)', function () {
    [$user, $token] = authUser();
    $user->createToken('other-device'); // другой девайс не трогаем

    $this->postJson('/api/v1/auth/logout', [], bearer($token))->assertNoContent();

    $this->assertDatabaseCount('personal_access_tokens', 1);
    $this->app['auth']->forgetGuards(); // сброс кэша guard между запросами в одном тесте
    $this->getJson('/api/v1/auth/me', bearer($token))->assertStatus(401);
});

it('первая активация specialist шлёт SpecialistActivated один раз', function () {
    Event::fake([SpecialistActivated::class]);
    FakeWalletService::bind();
    [$user, $token] = authUser();

    $this->patchJson('/api/v1/auth/role', ['active_role' => 'specialist'], bearer($token))
        ->assertOk()
        ->assertJsonPath('data.active_role', 'specialist')
        ->assertJsonPath('data.is_specialist_activated', true);

    expect($user->fresh()->is_specialist_activated)->toBeTrue();

    Event::assertDispatched(SpecialistActivated::class, fn (SpecialistActivated $e) => $e->user->id === $user->id);
    Event::assertDispatchedTimes(SpecialistActivated::class, 1);
});

it('повторное включение роли specialist не шлёт SpecialistActivated снова', function () {
    Event::fake([SpecialistActivated::class]);
    FakeWalletService::bind();
    [$user, $token] = authUser();

    $this->patchJson('/api/v1/auth/role', ['active_role' => 'specialist'], bearer($token))->assertOk();
    $this->patchJson('/api/v1/auth/role', ['active_role' => 'client'], bearer($token))
        ->assertOk()
        ->assertJsonPath('data.active_role', 'client')
        ->assertJsonPath('data.is_specialist_activated', true);
    $this->patchJson('/api/v1/auth/role', ['active_role' => 'specialist'], bearer($token))->assertOk();

    Event::assertDispatchedTimes(SpecialistActivated::class, 1);
});

it('уже активированный мастер не получает событие при смене роли', function () {
    Event::fake([SpecialistActivated::class]);
    FakeWalletService::bind();
    [$user, $token] = authUser(['active_role' => 'client', 'is_specialist_activated' => true]);

    $this->patchJson('/api/v1/auth/role', ['active_role' => 'specialist'], bearer($token))->assertOk();

    Event::assertNotDispatched(SpecialistActivated::class);
});

it('не начисляет приветственный бонус при активации мастера', function () {
    [$user, $token] = authUser();

    $this->patchJson('/api/v1/auth/role', ['active_role' => 'specialist'], bearer($token))
        ->assertOk();

    expect(WalletTransaction::query()->where('user_id', $user->id)->count())->toBe(0);

    $wallet = Wallet::query()->where('user_id', $user->id)->first();

    if ($wallet !== null) {
        expect($wallet->bonus_balance_tjs)->toBe('0.00')
            ->and($wallet->balance_tjs)->toBe('0.00');
    }
});

it('валидирует active_role', function () {
    [$user, $token] = authUser();

    $this->patchJson('/api/v1/auth/role', ['active_role' => 'admin'], bearer($token))
        ->assertStatus(422)
        ->assertJsonValidationErrors('active_role');

    $this->patchJson('/api/v1/auth/role', [], bearer($token))
        ->assertStatus(422);
});

it('DELETE /auth/account анонимизирует, отзывает токены, dispatch AccountDeleted', function () {
    Event::fake([AccountDeleted::class]);
    FakeWalletService::bind();
    [$user, $token] = authUser([
        'name' => 'Усто Карим',
        'avatar_url' => 'https://cdn.example/avatar.jpg',
        'fcm_token' => 'fcm-secret',
    ]);
    $user->createToken('other-device');

    $this->deleteJson('/api/v1/auth/account', [], bearer($token))->assertNoContent();

    $fresh = User::withTrashed()->findOrFail($user->id);

    expect($fresh->name)->toBe('Удалённый аккаунт')
        ->and($fresh->status->value)->toBe('deleted')
        ->and($fresh->avatar_url)->toBeNull()
        ->and($fresh->fcm_token)->toBeNull()
        ->and($fresh->phone)->toBeNull()
        ->and($fresh->deleted_at)->not->toBeNull();

    $this->assertDatabaseCount('personal_access_tokens', 0);
    $this->app['auth']->forgetGuards(); // сброс кэша guard между запросами в одном тесте
    $this->getJson('/api/v1/auth/me', bearer($token))->assertStatus(401);

    Event::assertDispatched(AccountDeleted::class, fn (AccountDeleted $e) => $e->user->id === $user->id);
    Event::assertDispatchedTimes(AccountDeleted::class, 1);
});

it('удаление аккаунта идемпотентно (повтор — no-op, без второго события)', function () {
    Event::fake([AccountDeleted::class]);
    FakeWalletService::bind();
    [$user, $token] = authUser();

    $this->deleteJson('/api/v1/auth/account', [], bearer($token))->assertNoContent();

    $service = app(AccountService::class);
    $service->deleteAccount(User::withTrashed()->findOrFail($user->id));
    $service->deleteAccount(User::withTrashed()->findOrFail($user->id));

    Event::assertDispatchedTimes(AccountDeleted::class, 1);
});

it('после удаления номер можно зарегистрировать заново', function () {
    Event::fake([AccountDeleted::class]);
    $wallets = FakeWalletService::bind();
    [$user, $token] = authUser();
    $phone = $user->phone;

    $this->deleteJson('/api/v1/auth/account', [], bearer($token))->assertNoContent();

    $this->postJson('/api/v1/auth/send-otp', ['phone' => $phone])->assertStatus(202);
    $this->postJson('/api/v1/auth/verify-otp', ['phone' => $phone, 'code' => '1111'])
        ->assertOk()
        ->assertJsonPath('data.is_new_user', true)
        ->assertJsonPath('data.user.phone', $phone);

    $this->assertDatabaseCount('users', 2); // старая анонимная строка + новый аккаунт
    expect($wallets->createdWallets)->toHaveCount(1); // кошелёк только новому аккаунту
});

it('гость не может удалять/менять роль/разлогиниваться', function () {
    $this->deleteJson('/api/v1/auth/account')->assertStatus(401);
    $this->patchJson('/api/v1/auth/role', ['active_role' => 'specialist'])->assertStatus(401);
    $this->patchJson('/api/v1/auth/fcm-token', ['fcm_token' => 'x'])->assertStatus(401);
    $this->postJson('/api/v1/auth/logout')->assertStatus(401);
});

it('PATCH /auth/profile меняет имя', function () {
    [$user, $token] = authUser(['name' => 'Пользователь']);

    $this->patchJson('/api/v1/auth/profile', ['name' => '  Усто Карим  '], bearer($token))
        ->assertOk()
        ->assertJsonPath('data.name', 'Усто Карим');

    expect($user->fresh()->name)->toBe('Усто Карим');
});

it('PATCH /auth/profile отклоняет пустое имя и телефон в имени', function (string $name) {
    [$user, $token] = authUser(['name' => 'Карим']);

    $this->patchJson('/api/v1/auth/profile', ['name' => $name], bearer($token))
        ->assertStatus(422)
        ->assertJsonValidationErrors('name');

    expect($user->fresh()->name)->toBe('Карим');
})->with(['', 'К', 'Карим 90 123-45-67', '+992901234567']);
