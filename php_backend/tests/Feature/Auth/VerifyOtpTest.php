<?php

declare(strict_types=1);

use App\Modules\Auth\Models\User;
use Illuminate\Support\Facades\Cache;
use Tests\Feature\Auth\Support\FakeWalletService;

const VERIFY_PHONE = '+992901234567';

function sendOtpFor(string $phone): void
{
    test()->postJson('/api/v1/auth/send-otp', ['phone' => $phone])->assertStatus(202);
}

it('создаёт user + wallet + sanctum token при первом входе', function () {
    $wallets = FakeWalletService::bind();

    sendOtpFor(VERIFY_PHONE);

    $response = $this->postJson('/api/v1/auth/verify-otp', ['phone' => VERIFY_PHONE, 'code' => '1111'])
        ->assertOk()
        ->assertJsonStructure([
            'data' => [
                'token',
                'is_new_user',
                'user' => ['id', 'phone', 'name', 'avatar_url', 'city_id', 'active_role', 'is_specialist_activated', 'locale', 'status', 'created_at'],
            ],
        ])
        ->assertJsonPath('data.is_new_user', true)
        ->assertJsonPath('data.user.phone', VERIFY_PHONE)
        ->assertJsonPath('data.user.active_role', 'client')
        ->assertJsonPath('data.user.status', 'active')
        ->assertJsonPath('data.user.is_specialist_activated', false);

    $user = User::where('phone', VERIFY_PHONE)->firstOrFail();

    expect($response->json('data.user.id'))->toBe($user->id)->toBeUuidV7()
        ->and($wallets->createdWallets)->toBe([$user->id])
        ->and($wallets->welcomeBonuses)->toBe([]); // бонус только при активации мастера

    $this->assertDatabaseCount('personal_access_tokens', 1);
    $this->assertDatabaseHas('personal_access_tokens', ['tokenable_id' => $user->id, 'name' => 'api']);

    // Токен рабочий.
    $this->getJson('/api/v1/auth/me', ['Authorization' => 'Bearer '.$response->json('data.token')])
        ->assertOk()
        ->assertJsonPath('data.id', $user->id);

    // Код одноразовый.
    expect(Cache::get('otp:'.VERIFY_PHONE))->toBeNull();
});

it('пускает существующего пользователя без дубля (is_new_user=false)', function () {
    $wallets = FakeWalletService::bind();
    $user = User::factory()->create(['phone' => VERIFY_PHONE, 'name' => 'Усто Карим']);

    sendOtpFor(VERIFY_PHONE);

    $this->postJson('/api/v1/auth/verify-otp', ['phone' => VERIFY_PHONE, 'code' => '1111'])
        ->assertOk()
        ->assertJsonPath('data.is_new_user', false)
        ->assertJsonPath('data.user.name', 'Усто Карим');

    $this->assertDatabaseCount('users', 1);
    expect($wallets->createdWallets)->toBe([$user->id]); // createWallet идемпотентен по контракту
});

it('принимает локаль tg из Accept-Language при регистрации', function () {
    FakeWalletService::bind();
    sendOtpFor(VERIFY_PHONE);

    $this->postJson('/api/v1/auth/verify-otp', ['phone' => VERIFY_PHONE, 'code' => '1111'], ['Accept-Language' => 'tg'])
        ->assertOk()
        ->assertJsonPath('data.user.locale', 'tg');
});

it('отклоняет неверный код (422)', function () {
    FakeWalletService::bind();
    sendOtpFor(VERIFY_PHONE);

    $this->postJson('/api/v1/auth/verify-otp', ['phone' => VERIFY_PHONE, 'code' => '0000'])
        ->assertStatus(422)
        ->assertJsonValidationErrors('code');

    $this->assertDatabaseCount('users', 0);
});

it('даёт максимум 5 попыток ввода, затем 429', function () {
    FakeWalletService::bind();
    sendOtpFor(VERIFY_PHONE);

    for ($i = 0; $i < 5; $i++) {
        $this->postJson('/api/v1/auth/verify-otp', ['phone' => VERIFY_PHONE, 'code' => '0000'])
            ->assertStatus(422);
    }

    // Даже верный код после исчерпания попыток не проходит.
    $this->postJson('/api/v1/auth/verify-otp', ['phone' => VERIFY_PHONE, 'code' => '1111'])
        ->assertStatus(429)
        ->assertJsonStructure(['message', 'retry_after']);

    $this->assertDatabaseCount('users', 0);
});

it('отклоняет истёкший код (ttl 300с)', function () {
    FakeWalletService::bind();
    sendOtpFor(VERIFY_PHONE);

    $this->travel(301)->seconds();

    $this->postJson('/api/v1/auth/verify-otp', ['phone' => VERIFY_PHONE, 'code' => '1111'])
        ->assertStatus(422)
        ->assertJsonValidationErrors('code');
});

it('отклоняет verify без запрошенного OTP', function () {
    FakeWalletService::bind();

    $this->postJson('/api/v1/auth/verify-otp', ['phone' => VERIFY_PHONE, 'code' => '1111'])
        ->assertStatus(422)
        ->assertJsonValidationErrors('code');
});

it('валидирует phone и code в verify-otp', function () {
    $this->postJson('/api/v1/auth/verify-otp', ['phone' => '12345', 'code' => '1111'])
        ->assertStatus(422)
        ->assertJsonValidationErrors('phone');

    $this->postJson('/api/v1/auth/verify-otp', ['phone' => VERIFY_PHONE, 'code' => '12'])
        ->assertStatus(422)
        ->assertJsonValidationErrors('code');

    $this->postJson('/api/v1/auth/verify-otp', ['phone' => VERIFY_PHONE])
        ->assertStatus(422)
        ->assertJsonValidationErrors('code');
});

it('запрещает вход заблокированному аккаунту (403)', function () {
    FakeWalletService::bind();
    User::factory()->blocked()->create(['phone' => VERIFY_PHONE]);

    sendOtpFor(VERIFY_PHONE);

    $this->postJson('/api/v1/auth/verify-otp', ['phone' => VERIFY_PHONE, 'code' => '1111'])
        ->assertStatus(403);

    $this->assertDatabaseCount('personal_access_tokens', 0);
});