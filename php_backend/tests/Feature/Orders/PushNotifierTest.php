<?php

declare(strict_types=1);

use App\Modules\Auth\Models\User;
use App\Modules\Orders\Jobs\SendPushJob;
use App\Modules\Orders\Models\PushDelivery;
use App\Modules\Orders\Services\Push\FcmPushNotifier;
use App\Modules\Orders\Services\Push\LogPushNotifier;
use App\Support\Contracts\PushNotifierInterface;
use Illuminate\Log\Events\MessageLogged;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\Event;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Log;
use PHPUnit\Framework\Assert;

/*
| Push-инфраструктура: биндинг драйвера, LogPushNotifier, SendPushJob,
| FcmPushNotifier (JWT RS256 → oauth2 → FCM v1) и fallback в лог.
*/

it('binds push notifier by config driver', function () {
    config(['profi.push.driver' => 'log']);
    expect(app(PushNotifierInterface::class))->toBeInstanceOf(LogPushNotifier::class);

    config(['profi.push.driver' => 'fcm']);
    expect(app(PushNotifierInterface::class))->toBeInstanceOf(FcmPushNotifier::class);
});

it('log notifier writes the push to the log', function () {
    Log::spy();
    $user = User::factory()->create();

    (new LogPushNotifier)->send($user, 'Заголовок', 'Текст', ['order_id' => 'abc']);

    Log::shouldHaveReceived('info')->once()->withArgs(function (string $message, array $context) use ($user): bool {
        return $message === 'push.sent'
            && $context['user_id'] === $user->id
            && $context['title'] === 'Заголовок'
            && $context['body'] === 'Текст'
            && $context['data']['order_id'] === 'abc';
    });
});

it('send push job delivers through the bound notifier', function () {
    $received = [];
    $fake = new class($received) implements PushNotifierInterface
    {
        public function __construct(private array &$received) {}

        public function send(User $user, string $title, string $body, array $data = []): void
        {
            $this->received[] = [$user->id, $title, $body, $data];
        }
    };
    $this->app->instance(PushNotifierInterface::class, $fake);

    $user = User::factory()->create();
    SendPushJob::dispatchSync($user, 'T', 'B', ['type' => 'test']);

    expect($received)->toHaveCount(1)
        ->and($received[0][0])->toBe($user->id)
        ->and($received[0][1])->toBe('T')
        ->and($received[0][2])->toBe('B')
        ->and($received[0][3])->toBe(['type' => 'test']);
});

it('fcm notifier falls back to log when credentials are missing', function () {
    Log::spy();
    Http::fake();

    config(['profi.push.driver' => 'fcm', 'profi.push.fcm.project_id' => null, 'profi.push.fcm.credentials' => null]);

    $user = User::factory()->create(['fcm_token' => 'token-123']);
    (new FcmPushNotifier)->send($user, 'T', 'B');

    Log::shouldHaveReceived('info')->once()->withArgs(fn (string $message): bool => $message === 'push.sent');
    Http::assertNothingSent();
});

it('fcm notifier skips users without fcm token', function () {
    Http::fake();
    config(['profi.push.driver' => 'fcm', 'profi.push.fcm.project_id' => 'profi-tj', 'profi.push.fcm.credentials' => null]);

    $user = User::factory()->create(['fcm_token' => null]);
    (new FcmPushNotifier)->send($user, 'T', 'B');

    // Без credentials — fallback в лог, HTTP не используется.
    Http::assertNothingSent();
});

/**
 * RSA-ключ для подписи JWT: создаётся на лету, в репозитории его нет.
 */
function fcmTestPrivateKey(): string
{
    if (! function_exists('openssl_pkey_new')) {
        Assert::markTestSkipped('openssl extension is not available.');
    }

    $opensslConfig = array_filter([
        'private_key_bits' => 2048,
        'private_key_type' => OPENSSL_KEYTYPE_RSA,
        'config' => 'C:/Users/Farzod/tools/php/extras/ssl/openssl.cnf',
    ], fn ($v, $k) => $k !== 'config' || file_exists($v), ARRAY_FILTER_USE_BOTH);

    $key = openssl_pkey_new($opensslConfig);
    if ($key === false) {
        Assert::markTestSkipped('Cannot generate RSA key (openssl config).');
    }
    openssl_pkey_export($key, $privateKeyPem, null, $opensslConfig);

    return $privateKeyPem;
}

it('fcm notifier signs jwt, gets oauth token and sends FCM v1 message', function () {
    $privateKeyPem = fcmTestPrivateKey();

    $credentialsPath = tempnam(sys_get_temp_dir(), 'fcm-creds-');
    file_put_contents($credentialsPath, json_encode([
        'type' => 'service_account',
        'client_email' => 'push@profi-tj.iam.gserviceaccount.com',
        'private_key' => $privateKeyPem,
    ]));

    try {
        config([
            'profi.push.driver' => 'fcm',
            'profi.push.fcm.project_id' => 'profi-tj',
            'profi.push.fcm.credentials' => $credentialsPath,
        ]);

        Http::fake([
            'oauth2.googleapis.com/*' => Http::response(['access_token' => 'ya29.test-token', 'expires_in' => 3600]),
            'fcm.googleapis.com/*' => Http::response(['name' => 'projects/profi-tj/messages/0']),
        ]);

        $user = User::factory()->create(['fcm_token' => 'device-token-123']);
        (new FcmPushNotifier)->send($user, 'Новый заказ', 'Текст пуша', ['order_id' => 'order-1']);

        // OAuth2: JWT-assertion из трёх base64url-сегментов.
        Http::assertSent(function ($request): bool {
            if (! str_contains($request->url(), 'oauth2.googleapis.com/token')) {
                return false;
            }
            $assertion = $request->data()['assertion'] ?? '';

            return $request->data()['grant_type'] === 'urn:ietf:params:oauth:grant-type:jwt-bearer'
                && count(explode('.', $assertion)) === 3;
        });

        // FCM v1: bearer token + message.token/notification/data.
        Http::assertSent(function ($request): bool {
            return str_contains($request->url(), 'fcm.googleapis.com/v1/projects/profi-tj/messages:send')
                && $request->hasHeader('Authorization', 'Bearer ya29.test-token')
                && $request->data()['message']['token'] === 'device-token-123'
                && $request->data()['message']['notification']['title'] === 'Новый заказ'
                && $request->data()['message']['notification']['body'] === 'Текст пуша'
                && $request->data()['message']['data']['order_id'] === 'order-1';
        });
    } finally {
        @unlink($credentialsPath);
    }
});

/**
 * FCM настроен, OAuth-токен уже в кэше: запрос идёт сразу на отправку.
 */
function sendThroughFakeFcm(User $user, int $status, array $body): void
{
    $email = 'push@profi-tj.iam.gserviceaccount.com';
    $credentialsPath = tempnam(sys_get_temp_dir(), 'fcm-creds-');
    file_put_contents($credentialsPath, json_encode(['client_email' => $email, 'private_key' => 'unused']));
    Cache::put('push.fcm.access_token:'.md5($email), 'ya29.cached', 60);
    config(['profi.push.fcm.project_id' => 'profi-tj', 'profi.push.fcm.credentials' => $credentialsPath]);
    Http::fake(['fcm.googleapis.com/*' => Http::response($body, $status)]);

    try {
        (new FcmPushNotifier)->send($user, 'T', 'B');
    } finally {
        @unlink($credentialsPath);
    }
}

it('fcm notifier throws on a temporary failure so the job retries', function (int $status) {
    $user = User::factory()->create(['fcm_token' => 'token']);

    expect(fn () => sendThroughFakeFcm($user, $status, []))->toThrow(RuntimeException::class);
    expect($user->fresh()->fcm_token)->toBe('token');
})->with([429, 500, 503]);

it('fcm notifier forgets an unregistered device token', function () {
    $user = User::factory()->create(['fcm_token' => 'dead-token']);

    sendThroughFakeFcm($user, 404, ['error' => ['details' => [['errorCode' => 'UNREGISTERED']]]]);

    expect($user->fresh()->fcm_token)->toBeNull();
});

/**
 * Одна попытка SendPushJob через настоящий FcmPushNotifier.
 * Возвращает исключение, с которым упала джоба, или null.
 */
function attemptFcmPushJob(User $user, string $privateKey): ?Throwable
{
    $credentialsPath = tempnam(sys_get_temp_dir(), 'fcm-creds-');
    file_put_contents($credentialsPath, json_encode([
        'client_email' => 'push@profi-tj.iam.gserviceaccount.com',
        'private_key' => $privateKey,
    ]));
    config([
        'profi.push.driver' => 'fcm',
        'profi.push.fcm.project_id' => 'profi-tj',
        'profi.push.fcm.credentials' => $credentialsPath,
    ]);

    try {
        SendPushJob::dispatchSync($user, 'T', 'B', ['type' => 'test'], 'fcm-test-key');

        return null;
    } catch (Throwable $e) {
        return $e;
    } finally {
        @unlink($credentialsPath);
    }
}

it('keeps the delivery pending on an oauth failure and sends it on a later attempt', function (int $status, array $body) {
    $privateKey = fcmTestPrivateKey();
    Http::fake([
        'oauth2.googleapis.com/*' => Http::sequence()
            ->push($body, $status)
            ->push(['access_token' => 'ya29.fresh', 'expires_in' => 3600]),
        'fcm.googleapis.com/*' => Http::response(['name' => 'projects/profi-tj/messages/0']),
    ]);
    $user = User::factory()->create(['fcm_token' => 'token']);

    $error = attemptFcmPushJob($user, $privateKey);

    expect($error)->toBeInstanceOf(RuntimeException::class)
        ->and($error->getMessage())->toContain("HTTP {$status}");
    $delivery = PushDelivery::query()->sole();
    expect($delivery->status)->toBe(PushDelivery::STATUS_PENDING)
        ->and($delivery->sent_at)->toBeNull();
    Http::assertSentCount(1);

    expect(attemptFcmPushJob($user, $privateKey))->toBeNull();
    $delivery = PushDelivery::query()->sole();
    expect($delivery->status)->toBe(PushDelivery::STATUS_SENT)
        ->and($delivery->attempts)->toBe(2);
    Http::assertSentCount(3);
})->with([
    'unavailable' => [503, []],
    'rate limited' => [429, ['error' => 'rate_limit_exceeded']],
    'rejected key' => [400, ['error' => 'invalid_grant']],
    'unauthorized' => [401, ['error' => 'invalid_client']],
    'no token in the response' => [200, []],
]);

it('keeps the delivery pending when the jwt cannot be signed', function () {
    Http::fake();
    $user = User::factory()->create(['fcm_token' => 'token']);

    expect(attemptFcmPushJob($user, 'not-a-valid-key'))->toBeInstanceOf(Exception::class);

    expect(PushDelivery::query()->sole()->status)->toBe(PushDelivery::STATUS_PENDING);
    Http::assertNothingSent();
});

it('does not leak secrets when the oauth request fails', function () {
    $privateKey = fcmTestPrivateKey();
    $logged = '';
    Event::listen(MessageLogged::class, function (MessageLogged $log) use (&$logged): void {
        $logged .= $log->message.' '.json_encode($log->context);
    });
    Http::fake([
        'oauth2.googleapis.com/*' => Http::response([
            'error' => 'invalid_grant',
            'error_description' => 'secret-description',
            'id_token' => 'secret-token',
        ], 400),
    ]);

    $error = attemptFcmPushJob(User::factory()->create(['fcm_token' => 'token']), $privateKey);
    $jwt = Http::recorded()->first()[0]->data()['assertion'];

    expect($error)->not->toBeNull()
        ->and($logged)->toContain('push.fcm_error');

    foreach ([$logged, $error->getMessage()] as $output) {
        expect($output)->toContain('HTTP 400 (invalid_grant)')
            ->not->toContain('secret-')
            ->not->toContain('PRIVATE KEY')
            ->not->toContain($jwt);
    }
});

it('drops a rejected cached access token and gets a new one on the retry', function () {
    $privateKey = fcmTestPrivateKey();
    $cacheKey = 'push.fcm.access_token:'.md5('push@profi-tj.iam.gserviceaccount.com');
    Cache::put($cacheKey, 'ya29.stale', 3300);
    Http::fake([
        'oauth2.googleapis.com/*' => Http::response(['access_token' => 'ya29.fresh', 'expires_in' => 3600]),
        'fcm.googleapis.com/*' => Http::sequence()
            ->push(['error' => ['status' => 'UNAUTHENTICATED']], 401)
            ->push(['name' => 'projects/profi-tj/messages/0']),
    ]);
    $user = User::factory()->create(['fcm_token' => 'token']);

    expect(attemptFcmPushJob($user, $privateKey))->toBeInstanceOf(RuntimeException::class)
        ->and(Cache::has($cacheKey))->toBeFalse()
        ->and(PushDelivery::query()->sole()->status)->toBe(PushDelivery::STATUS_PENDING);

    expect(attemptFcmPushJob($user, $privateKey))->toBeNull()
        ->and(PushDelivery::query()->sole()->status)->toBe(PushDelivery::STATUS_SENT);
    Http::assertSent(fn ($request): bool => $request->hasHeader('Authorization', 'Bearer ya29.fresh'));
});

it('keeps the cached access token when fcm rejects the apns key', function () {
    $user = User::factory()->create(['fcm_token' => 'token']);

    expect(fn () => sendThroughFakeFcm($user, 401, ['error' => ['details' => [['errorCode' => 'THIRD_PARTY_AUTH_ERROR']]]]))
        ->toThrow(RuntimeException::class);

    expect(Cache::get('push.fcm.access_token:'.md5('push@profi-tj.iam.gserviceaccount.com')))->toBe('ya29.cached');
});
