<?php

declare(strict_types=1);

use App\Modules\Auth\Exceptions\OtpRateLimitException;
use App\Modules\Auth\Services\OtpService;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\RateLimiter;
use Illuminate\Validation\ValidationException;

const UNIT_PHONE = '+992901234567';
const UNIT_IP = '127.0.0.1';

it('генерирует фиксированный код 1111 в testing', function () {
    expect(app(OtpService::class)->generateCode())->toBe('1111');
});

it('send кладёт hash кода в cache с ttl и возвращает параметры', function () {
    $result = app(OtpService::class)->send(UNIT_PHONE, UNIT_IP);

    expect($result->channel)->toBe('telegram')
        ->and($result->expires_in)->toBe(300)
        ->and($result->retry_after)->toBe(60);

    $entry = Cache::get('otp:'.UNIT_PHONE);

    expect($entry['hash'])->toBe(hash('sha256', '1111'))
        ->and($entry['expires_at'])->toBeGreaterThan(now()->getTimestamp())
        ->and(RateLimiter::attempts('otp:verify:'.UNIT_PHONE))->toBe(0);
});

it('verify с верным кодом очищает cache', function () {
    $service = app(OtpService::class);
    $service->send(UNIT_PHONE, UNIT_IP);

    $service->verify(UNIT_PHONE, '1111');

    expect(Cache::get('otp:'.UNIT_PHONE))->toBeNull();
});

it('verify без записи бросает ValidationException', function () {
    app(OtpService::class)->verify(UNIT_PHONE, '1111');
})->throws(ValidationException::class);

it('неверный код увеличивает attempts и бросает ValidationException', function () {
    $service = app(OtpService::class);
    $service->send(UNIT_PHONE, UNIT_IP);

    try {
        $service->verify(UNIT_PHONE, '0000');
        $this->fail('Ожидалось ValidationException.');
    } catch (ValidationException $e) {
        expect($e->errors())->toHaveKey('code');
    }

    expect(RateLimiter::attempts('otp:verify:'.UNIT_PHONE))->toBe(1);
});

it('после 5 неверных попыток бросает OtpRateLimitException', function () {
    $service = app(OtpService::class);
    $service->send(UNIT_PHONE, UNIT_IP);

    for ($i = 0; $i < 5; $i++) {
        try {
            $service->verify(UNIT_PHONE, '0000');
        } catch (ValidationException) {
            // ожидаемо
        }
    }

    try {
        $service->verify(UNIT_PHONE, '1111');
        $this->fail('Ожидалось OtpRateLimitException.');
    } catch (OtpRateLimitException $e) {
        expect($e->retryAfter)->toBeGreaterThan(0)->toBeLessThanOrEqual(300);
    }
});

it('повторный send раньше 60с бросает OtpRateLimitException', function () {
    $service = app(OtpService::class);
    $service->send(UNIT_PHONE, UNIT_IP);

    try {
        $service->send(UNIT_PHONE, UNIT_IP);
        $this->fail('Ожидалось OtpRateLimitException.');
    } catch (OtpRateLimitException $e) {
        expect($e->retryAfter)->toBeGreaterThan(0)->toBeLessThanOrEqual(60);
    }

    $this->travel(61)->seconds();

    $service->send(UNIT_PHONE, UNIT_IP); // уже можно
    expect(Cache::get('otp:'.UNIT_PHONE))->toBeArray();
});

it('истёкший код не проходит verify', function () {
    $service = app(OtpService::class);
    $service->send(UNIT_PHONE, UNIT_IP);

    $this->travel(301)->seconds();

    $service->verify(UNIT_PHONE, '1111');
})->throws(ValidationException::class);
