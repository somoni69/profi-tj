<?php

declare(strict_types=1);

use App\Modules\Auth\Jobs\SendOtpJob;
use App\Modules\Auth\Services\LogOtpSender;
use App\Modules\Auth\Services\OsonSmsSender;
use App\Modules\Auth\Services\TelegramGatewaySender;
use Illuminate\Http\Client\Request;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Log;

const SENDER_PHONE = '+992901234567';

it('TelegramGatewaySender без токена возвращает неуспех (fallback sms)', function () {
    config(['profi.otp.telegram_gateway.token' => null]);
    Http::fake();

    $result = (new TelegramGatewaySender())->send(SENDER_PHONE, '1234');

    expect($result->success)->toBeFalse()->and($result->channel)->toBe('sms');
    Http::assertNothingSent();
});

it('TelegramGatewaySender шлёт POST в Gateway API и парсит ok=true', function () {
    config(['profi.otp.telegram_gateway.token' => 'tg-token']);
    Http::fake(['gatewayapi.telegram.org/*' => Http::response(['ok' => true, 'result' => []])]);

    $result = (new TelegramGatewaySender())->send(SENDER_PHONE, '1234');

    expect($result->success)->toBeTrue()->and($result->channel)->toBe('telegram');

    Http::assertSent(function (Request $request) {
        return str_contains($request->url(), 'gatewayapi.telegram.org/sendVerificationMessage')
            && $request->method() === 'POST'
            && $request['phone_number'] === '992901234567'
            && $request->hasHeader('Authorization', 'Bearer tg-token');
    });
});

it('TelegramGatewaySender при ok=false или HTTP-ошибке возвращает неуспех', function () {
    config(['profi.otp.telegram_gateway.token' => 'tg-token']);
    Http::fake(['gatewayapi.telegram.org/*' => Http::response(['ok' => false], 400)]);

    expect((new TelegramGatewaySender())->send(SENDER_PHONE, '1234')->success)->toBeFalse();

    Http::fake(['gatewayapi.telegram.org/*' => Http::response([], 500)]);

    expect((new TelegramGatewaySender())->send(SENDER_PHONE, '1234')->success)->toBeFalse();
});

it('OsonSmsSender без credentials возвращает неуспех', function () {
    config(['profi.otp.osonsms.login' => null, 'profi.otp.osonsms.password' => null]);
    Http::fake();

    $result = (new OsonSmsSender())->send(SENDER_PHONE, '1234');

    expect($result->success)->toBeFalse()->and($result->channel)->toBe('sms');
    Http::assertNothingSent();
});

it('OsonSmsSender шлёт подписанный запрос в api.osonsms.com', function () {
    config([
        'profi.otp.osonsms.login' => 'test-login',
        'profi.otp.osonsms.password' => 'test-pass',
        'profi.otp.osonsms.sender' => 'ProfiTJ',
    ]);
    Http::fake(['api.osonsms.com/*' => Http::response(['status' => 'ok', 'msg_id' => '1'])]);

    $result = (new OsonSmsSender())->send(SENDER_PHONE, '1234');

    expect($result->success)->toBeTrue()->and($result->channel)->toBe('sms');

    Http::assertSent(function (Request $request) {
        return str_contains($request->url(), 'api.osonsms.com/sendsms_v1.php')
            && $request['login'] === 'test-login'
            && $request['from'] === 'ProfiTJ'
            && $request['phone_number'] === '992901234567'
            && str_contains($request['msg'], '1234')
            && strlen($request['hash']) === 64;
    });
});

it('OsonSmsSender при error в ответе возвращает неуспех', function () {
    config([
        'profi.otp.osonsms.login' => 'test-login',
        'profi.otp.osonsms.password' => 'test-pass',
    ]);
    Http::fake(['api.osonsms.com/*' => Http::response(['error' => ['code' => 401, 'message' => 'bad login']])]);

    expect((new OsonSmsSender())->send(SENDER_PHONE, '1234')->success)->toBeFalse();
});

it('SendOtpJob доставляет код через OsonSmsSender', function () {
    config([
        'profi.otp.osonsms.login' => 'test-login',
        'profi.otp.osonsms.password' => 'test-pass',
    ]);
    Http::fake(['api.osonsms.com/*' => Http::response(['status' => 'ok'])]);

    (new SendOtpJob(SENDER_PHONE, '4321'))->handle(app(OsonSmsSender::class));

    Http::assertSent(fn (Request $request) => str_contains($request->url(), 'api.osonsms.com')
        && str_contains($request['msg'], '4321'));
});

it('LogOtpSender логирует код и не делает HTTP-запросов', function () {
    Log::shouldReceive('info')->once()->withArgs(fn (string $message, array $context) => str_contains($message, 'OTP')
        && $context['phone'] === SENDER_PHONE
        && $context['code'] === '1111');
    Http::fake();

    $result = (new LogOtpSender())->send(SENDER_PHONE, '1111');

    expect($result->success)->toBeTrue();
    Http::assertNothingSent();
});