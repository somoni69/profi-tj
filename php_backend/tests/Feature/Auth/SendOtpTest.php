<?php

declare(strict_types=1);

use App\Modules\Auth\Jobs\SendOtpJob;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Queue;
use Illuminate\Support\Facades\RateLimiter;

const SEND_OTP_PHONE = '+992901234567';

it('валидирует формат номера +992XXXXXXXXX', function (string $phone) {
    $this->postJson('/api/v1/auth/send-otp', ['phone' => $phone])
        ->assertStatus(422)
        ->assertJsonValidationErrors('phone');
})->with([
    'пустой' => '',
    'без плюса' => '992901234567',
    'чужой код' => '+991901234567',
    'короткий' => '+99290123456',
    'длинный' => '+9929012345678',
    'буквы' => '+99290abc4567',
]);

it('требует phone', function () {
    $this->postJson('/api/v1/auth/send-otp', [])
        ->assertStatus(422)
        ->assertJsonValidationErrors('phone');
});

it('отвечает 202 с channel, expires_in, retry_after', function () {
    Http::fake();

    $this->postJson('/api/v1/auth/send-otp', ['phone' => SEND_OTP_PHONE])
        ->assertStatus(202)
        ->assertJsonStructure(['data' => ['channel', 'expires_in', 'retry_after']])
        ->assertJsonPath('data.expires_in', 300)
        ->assertJsonPath('data.retry_after', 60)
        ->assertJsonPath('data.channel', 'telegram');

    Http::assertNothingSent(); // local/testing: реальная отправка не идёт
});

it('хранит в cache hash фиксированного кода 1111 (testing)', function () {
    $this->postJson('/api/v1/auth/send-otp', ['phone' => SEND_OTP_PHONE])->assertStatus(202);

    $entry = Cache::get('otp:'.SEND_OTP_PHONE);

    expect($entry)->toBeArray()
        ->and($entry['hash'])->toBe(hash('sha256', '1111'))
        ->and(RateLimiter::attempts('otp:verify:'.SEND_OTP_PHONE))->toBe(0);
});

it('ограничивает повторную отправку 1 раз в 60 секунд (429 + retry_after)', function () {
    $this->postJson('/api/v1/auth/send-otp', ['phone' => SEND_OTP_PHONE])->assertStatus(202);

    $response = $this->postJson('/api/v1/auth/send-otp', ['phone' => SEND_OTP_PHONE])
        ->assertStatus(429)
        ->assertJsonStructure(['message', 'retry_after']);

    expect($response->json('retry_after'))->toBeGreaterThan(0)->toBeLessThanOrEqual(60);
    expect($response->headers->get('Retry-After'))->not->toBeNull();

    // После ожидания 60с отправить снова можно.
    $this->travel(61)->seconds();

    $this->postJson('/api/v1/auth/send-otp', ['phone' => SEND_OTP_PHONE])->assertStatus(202);
});

it('ограничивает 5 отправок в сутки на номер+IP (429)', function () {
    for ($i = 0; $i < 5; $i++) {
        $this->postJson('/api/v1/auth/send-otp', ['phone' => SEND_OTP_PHONE])->assertStatus(202);
        $this->travel(61)->seconds();
    }

    $this->postJson('/api/v1/auth/send-otp', ['phone' => SEND_OTP_PHONE])
        ->assertStatus(429)
        ->assertJsonStructure(['retry_after']);

    // Другой номер с того же IP не заблокирован (лимит на номер+IP).
    $this->postJson('/api/v1/auth/send-otp', ['phone' => '+992907654321'])->assertStatus(202);
});

it('каскад: успешный Telegram Gateway → channel telegram, без SMS-джоба', function () {
    $this->app->detectEnvironment(fn () => 'production');
    config(['profi.otp.telegram_gateway.token' => 'tg-test-token']);
    Queue::fake();
    Http::fake(['gatewayapi.telegram.org/*' => Http::response(['ok' => true])]);

    $this->postJson('/api/v1/auth/send-otp', ['phone' => SEND_OTP_PHONE])
        ->assertStatus(202)
        ->assertJsonPath('data.channel', 'telegram');

    Http::assertSent(fn ($request) => str_contains($request->url(), 'gatewayapi.telegram.org/sendVerificationMessage')
        && $request['phone_number'] === SEND_OTP_PHONE);
    Queue::assertNothingPushed();
});

it('каскад: неудача Telegram → SendOtpJob (OsonSMS) в очереди, channel sms', function () {
    $this->app->detectEnvironment(fn () => 'production');
    config([
        'profi.otp.telegram_gateway.token' => 'tg-test-token',
        'profi.otp.osonsms.login' => 'sms-login',
        'profi.otp.osonsms.password' => 'sms-password',
    ]);
    Queue::fake();
    Http::fake(['gatewayapi.telegram.org/*' => Http::response(['ok' => false], 400)]);

    $this->postJson('/api/v1/auth/send-otp', ['phone' => SEND_OTP_PHONE])
        ->assertStatus(202)
        ->assertJsonPath('data.channel', 'sms');

    Queue::assertPushed(SendOtpJob::class, fn (SendOtpJob $job) => $job->phone === SEND_OTP_PHONE
        && preg_match('/^\d{4}$/', $job->code) === 1);
});

it('каскад: без Telegram-токена сразу fallback в очередь SMS', function () {
    $this->app->detectEnvironment(fn () => 'production');
    config([
        'profi.otp.telegram_gateway.token' => null,
        'profi.otp.osonsms.login' => 'sms-login',
        'profi.otp.osonsms.password' => 'sms-password',
    ]);
    Queue::fake();
    Http::fake();

    $this->postJson('/api/v1/auth/send-otp', ['phone' => SEND_OTP_PHONE])
        ->assertStatus(202)
        ->assertJsonPath('data.channel', 'sms');

    Queue::assertPushed(SendOtpJob::class);
    Http::assertNothingSent();
});
