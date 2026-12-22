<?php

declare(strict_types=1);

use App\Enums\AdminRole;
use App\Modules\Auth\Models\User;
use Illuminate\Support\Facades\Artisan;
use Illuminate\Support\Facades\Hash;

function makeOperator(string $login = 'operator_1', array $attributes = []): User
{
    $user = User::factory()->admin()->create($attributes);
    $user->forceFill(['login' => $login, 'password' => 'Test-pass-12345'])->save();

    return $user;
}

it('пускает по логину и паролю и выдаёт токен панели', function (): void {
    makeOperator();

    $response = $this->postJson('/api/v1/admin/login', ['login' => 'Operator_1', 'password' => 'Test-pass-12345'])
        ->assertOk()
        ->assertJsonPath('data.role', 'admin');

    $this->withToken($response->json('data.token'))->getJson('/api/v1/admin/me')->assertOk();
});

it('не различает неверный пароль и незнакомый логин', function (string $login, string $password): void {
    makeOperator();

    $this->postJson('/api/v1/admin/login', ['login' => $login, 'password' => $password])
        ->assertStatus(422)
        ->assertJsonPath('message', 'Неверный логин или пароль.');
})->with([
    ['operator_1', 'wrong-password'],
    ['nobody', 'Test-pass-12345'],
]);

it('не пускает заблокированного и пользователя без роли панели', function (array $attributes): void {
    makeOperator()->forceFill($attributes)->save();

    $this->postJson('/api/v1/admin/login', ['login' => 'operator_1', 'password' => 'Test-pass-12345'])
        ->assertStatus(422);
})->with([
    [['status' => 'blocked']],
    [['role' => 'client']],
]);

it('после пяти неудач отвечает 429 даже на верный пароль', function (): void {
    makeOperator();

    foreach (range(1, 5) as $attempt) {
        $this->postJson('/api/v1/admin/login', ['login' => 'operator_1', 'password' => 'wrong-password'])
            ->assertStatus(422);
    }

    $this->postJson('/api/v1/admin/login', ['login' => 'operator_1', 'password' => 'Test-pass-12345'])
        ->assertStatus(429)
        ->assertHeader('Retry-After');
});

it('команда создаёт администратора с паролем из 15 символов', function (): void {
    expect(Artisan::call('profi:admin-login', ['login' => 'new_operator']))->toBe(0);

    preg_match('/Пароль: (\S+)/u', Artisan::output(), $match);
    $user = User::query()->where('login', 'new_operator')->firstOrFail();

    expect(mb_strlen($match[1]))->toBe(15)
        ->and(Hash::check($match[1], $user->password))->toBeTrue()
        ->and($user->role)->toBe(AdminRole::Admin)
        ->and($user->phone)->toBeNull();
});

it('команда не меняет пароль существующему логину без --reset', function (): void {
    $hash = makeOperator()->password;

    $this->artisan('profi:admin-login', ['login' => 'operator_1'])->assertFailed();

    expect(User::query()->where('login', 'operator_1')->value('password'))->toBe($hash);
});
