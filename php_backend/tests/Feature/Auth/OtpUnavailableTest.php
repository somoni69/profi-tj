<?php

declare(strict_types=1);

use App\Modules\Auth\Jobs\SendOtpJob;
use Illuminate\Contracts\Queue\ShouldBeEncrypted;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Queue;
use Illuminate\Support\Facades\RateLimiter;

/*
| Код входа отправить нечем → честный 503, а не «код отправлен по SMS».
*/

const UNAVAILABLE_PHONE = '+992901112233';

beforeEach(function (): void {
    $this->app->detectEnvironment(fn () => 'production');
    config([
        'profi.otp.telegram_gateway.token' => null,
        'profi.otp.osonsms.login' => null,
        'profi.otp.osonsms.password' => null,
    ]);
    Queue::fake();
});

it('answers 503 and spends no limits when no channel is configured', function (): void {
    Http::fake();

    $this->postJson('/api/v1/auth/send-otp', ['phone' => UNAVAILABLE_PHONE])
        ->assertStatus(503)
        ->assertJsonPath('errors.code', 'otp_unavailable');

    Http::assertNothingSent();
    Queue::assertNothingPushed();

    expect(Cache::get('otp:'.UNAVAILABLE_PHONE))->toBeNull()
        ->and(RateLimiter::attempts('otp:daily:'.UNAVAILABLE_PHONE))->toBe(0)
        ->and(RateLimiter::attempts('otp:global-daily'))->toBe(0);
});

it('answers 503 and returns daily limits when Telegram refuses and SMS is not configured', function (): void {
    config(['profi.otp.telegram_gateway.token' => 'tg-test-token']);
    Http::fake(['gatewayapi.telegram.org/*' => Http::response(['ok' => false], 400)]);

    $this->postJson('/api/v1/auth/send-otp', ['phone' => UNAVAILABLE_PHONE])
        ->assertStatus(503)
        ->assertJsonPath('errors.code', 'otp_unavailable');

    Queue::assertNothingPushed();

    expect(Cache::get('otp:'.UNAVAILABLE_PHONE))->toBeNull()
        ->and((int) RateLimiter::attempts('otp:daily:'.UNAVAILABLE_PHONE))->toBe(0);
});

it('stops sending when the service-wide daily limit is reached', function (): void {
    config([
        'profi.otp.telegram_gateway.token' => 'tg-test-token',
        'profi.otp.global_daily_limit' => 2,
    ]);
    Http::fake(['gatewayapi.telegram.org/*' => Http::response(['ok' => true])]);

    $this->postJson('/api/v1/auth/send-otp', ['phone' => '+992901110001'])->assertStatus(202);
    $this->postJson('/api/v1/auth/send-otp', ['phone' => '+992901110002'])->assertStatus(202);
    $this->postJson('/api/v1/auth/send-otp', ['phone' => '+992901110003'])->assertStatus(429);

    Http::assertSentCount(2);
});

it('encrypts the queued code', function (): void {
    expect(new SendOtpJob(UNAVAILABLE_PHONE, '1234'))->toBeInstanceOf(ShouldBeEncrypted::class);
});
