<?php

declare(strict_types=1);

use App\Http\Middleware\EnsureUserIsActive;
use App\Modules\Auth\Events\AccountDeleted;
use App\Modules\Auth\Models\User;
use App\Modules\Auth\Services\AccountService;
use Illuminate\Support\Facades\Event;
use Laravel\Sanctum\Sanctum;
use Tests\Feature\Auth\Support\FakeWalletService;

/*
| Идемпотентность удаления аккаунта (аудит B-L8).
|
| Повторный DELETE /auth/account (или повторный вызов deleteAccount,
| или повторная доставка события AccountDeleted) — безопасный no-op:
| данные не теряются, событие шлётся один раз, ошибок нет.
*/

it('treats a repeated DELETE /auth/account as a no-op', function (): void {
    Event::fake([AccountDeleted::class]);
    FakeWalletService::bind();

    $user = User::factory()->create(['name' => 'Усто Карим']);
    Sanctum::actingAs($user);

    // EnsureUserIsActive блокирует удалённый/заблокированный аккаунт (403) —
    // это отдельная осознанная защита (аудит C6). Здесь отключаем её,
    // чтобы проверить идемпотентность самого эндпоинта удаления.
    $this->withoutMiddleware(EnsureUserIsActive::class);

    $this->deleteJson('/api/v1/auth/account')->assertNoContent();
    $this->deleteJson('/api/v1/auth/account')->assertNoContent();

    Event::assertDispatchedTimes(AccountDeleted::class, 1);

    $fresh = User::withTrashed()->findOrFail($user->id);

    expect($fresh->status->value)->toBe('deleted')
        ->and($fresh->name)->toBe('Удалённый аккаунт')
        ->and($fresh->deleted_at)->not->toBeNull();
});

it('does not re-anonymize or lose data on repeated deleteAccount calls', function (): void {
    Event::fake([AccountDeleted::class]);
    FakeWalletService::bind();

    $user = User::factory()->create();
    $service = app(AccountService::class);

    $service->deleteAccount($user);

    $afterFirst = User::withTrashed()->findOrFail($user->id);
    $phone = $afterFirst->phone;

    $service->deleteAccount(User::withTrashed()->findOrFail($user->id));
    $service->deleteAccount(User::withTrashed()->findOrFail($user->id));

    $afterRepeat = User::withTrashed()->findOrFail($user->id);

    // Tombstone телефона не перегенерируется, имя/статус не меняются.
    expect($afterRepeat->phone)->toBe($phone)
        ->and($afterRepeat->name)->toBe('Удалённый аккаунт')
        ->and($afterRepeat->status->value)->toBe('deleted');

    Event::assertDispatchedTimes(AccountDeleted::class, 1);
});

it('revokes the api token, so a repeated request with it is unauthorized', function (): void {
    Event::fake([AccountDeleted::class]);
    FakeWalletService::bind();

    $user = User::factory()->create();
    $token = $user->createToken('api')->plainTextToken;
    $headers = ['Authorization' => 'Bearer '.$token];

    $this->deleteJson('/api/v1/auth/account', [], $headers)->assertNoContent();

    // Сброс кэша guard между запросами в одном тесте (имитируем новый
    // процесс): иначе sanctum-guard остался бы с уже удалённым аккаунтом.
    $this->app['auth']->forgetGuards();

    // Токен отозван удалением аккаунта — повторный запрос не аутентифицирован.
    $this->deleteJson('/api/v1/auth/account', [], $headers)->assertStatus(401);
});
