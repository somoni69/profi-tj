<?php

declare(strict_types=1);

use App\Modules\Auth\Models\User;
use Illuminate\Support\Facades\RateLimiter;
use Laravel\Sanctum\Sanctum;

/*
| M9/M10/M25/L12 (аудит 27.11.2026): попытки OTP на номер, дневной лимит
| по номеру (не зависит от IP), смена локали, /user без is_admin.
| B-H2: суточный лимит отправки OTP по IP + throttle на маршруте send-otp
| (защита от пампинга SMS/Telegram по чужим номерам с одного адреса).
*/

it('keeps verify attempts across code resends (M9: 5 на номер, не на код)', function () {
    $phone = '+992900000001';

    $this->postJson('/api/v1/auth/send-otp', ['phone' => $phone])->assertStatus(202);

    for ($i = 0; $i < 3; $i++) {
        $this->postJson('/api/v1/auth/verify-otp', ['phone' => $phone, 'code' => '0000'])
            ->assertStatus(422);
    }

    $this->travel(61)->seconds();
    $this->postJson('/api/v1/auth/send-otp', ['phone' => $phone])->assertStatus(202);

    for ($i = 0; $i < 2; $i++) {
        $this->postJson('/api/v1/auth/verify-otp', ['phone' => $phone, 'code' => '0000'])
            ->assertStatus(422);
    }

    // Шестая попытка суммарно — лимит, хотя код свежий.
    $this->postJson('/api/v1/auth/verify-otp', ['phone' => $phone, 'code' => '0000'])
        ->assertStatus(429);
});

it('verify-otp throttled per IP even when each request uses a fresh phone', function () {
    // verify-otp идёт с одного IP (проверяем throttle:otp-verify), а send-otp —
    // с разных IP, иначе его закроет throttle:otp-send (5/мин на IP, B-H2).
    $verifyIp = '198.51.100.7';

    for ($i = 0; $i < 30; $i++) {
        $phone = '+992'.(900000000 + $i);
        $this->postJson('/api/v1/auth/send-otp', ['phone' => $phone], ['X-Forwarded-For' => '198.51.100.'.(100 + $i)])
            ->assertStatus(202);
        $this->postJson('/api/v1/auth/verify-otp', ['phone' => $phone, 'code' => '0000'], ['X-Forwarded-For' => $verifyIp])
            ->assertStatus(422);
    }

    $phone = '+992900000099';
    $this->postJson('/api/v1/auth/send-otp', ['phone' => $phone], ['X-Forwarded-For' => '198.51.100.199'])
        ->assertStatus(202);
    $this->postJson('/api/v1/auth/verify-otp', ['phone' => $phone, 'code' => '0000'], ['X-Forwarded-For' => $verifyIp])
        ->assertStatus(429);
});

it('daily OTP limit follows the phone, not a spoofable IP (M10)', function () {
    $phone = '+992900000003';

    for ($i = 0; $i < 5; $i++) {
        $this->postJson('/api/v1/auth/send-otp', ['phone' => $phone], ['X-Forwarded-For' => "203.0.113.{$i}"])
            ->assertStatus(202);
        $this->travel(61)->seconds();
    }

    $this->postJson('/api/v1/auth/send-otp', ['phone' => $phone], ['X-Forwarded-For' => '203.0.113.99'])
        ->assertStatus(429);
});

it('blocks the 21st OTP send from one IP with different phones (B-H2)', function () {
    $ip = '203.0.113.77';

    // 20 успешных отправок с одного IP на РАЗНЫЕ номера.
    for ($i = 0; $i < 20; $i++) {
        $this->postJson('/api/v1/auth/send-otp', ['phone' => '+992'.(910000000 + $i)], ['X-Forwarded-For' => $ip])
            ->assertStatus(202);

        // Пауза сбрасывает минутный throttle маршрута — проверяем именно
        // суточный лимит по IP из OtpService.
        $this->travel(61)->seconds();
    }

    // 21-я отправка с того же IP — 429 (суточный лимит по IP).
    $response = $this->postJson('/api/v1/auth/send-otp', ['phone' => '+992910000099'], ['X-Forwarded-For' => $ip])
        ->assertStatus(429)
        ->assertJsonStructure(['message', 'retry_after']);

    expect($response->json('message'))->toBe('Слишком много запросов. Повторите позже.');
    expect(RateLimiter::attempts('otp:ip-daily:'.$ip))->toBe(20);

    // Другой IP не затронут — счётчики по IP независимы.
    $this->postJson('/api/v1/auth/send-otp', ['phone' => '+992910000098'], ['X-Forwarded-For' => '203.0.113.78'])
        ->assertStatus(202);
});

it('keeps the 5/day limit per phone and does not trip the IP limit on success (B-H2)', function () {
    $ip = '203.0.113.80';
    $phone = '+992920000001';

    for ($i = 0; $i < 5; $i++) {
        $this->postJson('/api/v1/auth/send-otp', ['phone' => $phone], ['X-Forwarded-For' => $ip])
            ->assertStatus(202);
        $this->travel(61)->seconds();
    }

    // 6-я отправка на тот же номер — лимит по номеру (5/сут), не по IP.
    $this->postJson('/api/v1/auth/send-otp', ['phone' => $phone], ['X-Forwarded-For' => $ip])
        ->assertStatus(429)
        ->assertJsonPath('message', 'Слишком много запросов. Повторите позже.');

    // IP-лимит (20/сут) ложно не сработал: другой номер с того же IP проходит.
    $this->postJson('/api/v1/auth/send-otp', ['phone' => '+992920000002'], ['X-Forwarded-For' => $ip])
        ->assertStatus(202);

    expect(RateLimiter::attempts('otp:ip-daily:'.$ip))->toBe(6);
    expect(RateLimiter::attempts('otp:daily:'.$phone))->toBe(5);
});

it('throttles send-otp per IP: the 6th request within a minute is rejected (B-H2)', function () {
    $ip = '203.0.113.81';

    for ($i = 0; $i < 5; $i++) {
        $this->postJson('/api/v1/auth/send-otp', ['phone' => '+992'.(930000000 + $i)], ['X-Forwarded-For' => $ip])
            ->assertStatus(202);
    }

    // 6-я отправка за минуту с того же IP — throttle middleware маршрута.
    $this->postJson('/api/v1/auth/send-otp', ['phone' => '+992930000099'], ['X-Forwarded-For' => $ip])
        ->assertStatus(429)
        ->assertHeader('Retry-After');

    // Сервис не вызывался — суточный счётчик по IP не вырос.
    expect(RateLimiter::attempts('otp:ip-daily:'.$ip))->toBe(5);
});

it('allows changing locale after registration (M25)', function () {
    $user = User::factory()->create(['locale' => 'ru']);
    Sanctum::actingAs($user);

    $this->patchJson('/api/v1/auth/locale', ['locale' => 'tg'])
        ->assertOk()
        ->assertJsonPath('data.locale', 'tg');

    expect($user->fresh()->locale)->toBe('tg');

    $this->patchJson('/api/v1/auth/locale', ['locale' => 'en'])
        ->assertStatus(422);
});

it('parses compound Accept-Language on registration (M25)', function () {
    $phone = '+992900000004';

    $this->postJson('/api/v1/auth/send-otp', ['phone' => $phone], ['Accept-Language' => 'tg-TJ,ru;q=0.9'])
        ->assertStatus(202);

    $this->postJson('/api/v1/auth/verify-otp', ['phone' => $phone, 'code' => '1111'], ['Accept-Language' => 'tg-TJ,ru;q=0.9'])
        ->assertOk()
        ->assertJsonPath('data.user.locale', 'tg');
});

it('GET /user returns a resource without is_admin (L12)', function () {
    Sanctum::actingAs(User::factory()->admin()->create());

    $this->getJson('/api/v1/user')
        ->assertOk()
        ->assertJsonMissingPath('is_admin')
        ->assertJsonMissingPath('data.is_admin');
});
