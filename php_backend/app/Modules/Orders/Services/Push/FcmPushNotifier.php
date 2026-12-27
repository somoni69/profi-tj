<?php

declare(strict_types=1);

namespace App\Modules\Orders\Services\Push;

use App\Modules\Auth\Models\User;
use App\Support\Contracts\PushNotifierInterface;
use Illuminate\Http\Client\ConnectionException;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Log;
use RuntimeException;
use Throwable;

/**
 * FCM HTTP v1: service-account JWT (RS256, openssl) → oauth2 access token →
 * POST https://fcm.googleapis.com/v1/projects/{project}/messages:send.
 *
 * Credentials: config('profi.push.fcm.credentials') — путь к service-account json.
 * При отсутствии конфига/credentials — fallback на LogPushNotifier.
 *
 * Сбой, из-за которого push не ушёл, пробрасывается: иначе SendPushJob отметил бы
 * доставку выполненной. Это нет связи, 429, 5xx и 401 от FCM, а также любой сбой
 * получения OAuth-токена. Неверный ключ повтор не исправит, но без токена не уходит
 * ни один push: джобы должны попасть в failed_jobs, откуда их можно перезапустить
 * после исправления конфига. Остальные отказы FCM по конкретному сообщению только
 * пишутся в лог.
 */
class FcmPushNotifier implements PushNotifierInterface
{
    private const TOKEN_URL = 'https://oauth2.googleapis.com/token';

    /** Два запроса (токен + отправка) должны уложиться в timeout SendPushJob. */
    private const TIMEOUT_SECONDS = 5;

    private const SCOPE = 'https://www.googleapis.com/auth/firebase.messaging';

    public function send(User $user, string $title, string $body, array $data = []): void
    {
        $projectId = config('profi.push.fcm.project_id');
        $credentialsPath = config('profi.push.fcm.credentials');

        $credentials = $this->loadCredentials(is_string($credentialsPath) ? $credentialsPath : null);

        if (! $projectId || $credentials === null) {
            // Конфиг не задан — безопасный fallback в лог.
            (new LogPushNotifier)->send($user, $title, $body, $data);

            return;
        }

        if (! $user->fcm_token) {
            Log::debug('push.skipped: no fcm_token', ['user_id' => $user->id]);

            return;
        }

        $retryStatus = null;

        try {
            $accessToken = $this->accessToken($credentials);

            $response = Http::withToken($accessToken)
                ->acceptJson()
                ->timeout(self::TIMEOUT_SECONDS)
                ->post("https://fcm.googleapis.com/v1/projects/{$projectId}/messages:send", [
                    'message' => [
                        'token' => $user->fcm_token,
                        'notification' => ['title' => $title, 'body' => $body],
                        'data' => array_map(static fn ($value): string => (string) $value, $data),
                    ],
                ]);

            if (! $response->successful()) {
                Log::warning('push.fcm_failed', [
                    'user_id' => $user->id,
                    'status' => $response->status(),
                    'body' => $response->body(),
                ]);

                if ($response->status() === 429 || $response->serverError()) {
                    $retryStatus = $response->status();
                } elseif ($response->status() === 401) {
                    $retryStatus = 401;

                    // Токен отозван или устарел: повтор джобы получит новый.
                    // THIRD_PARTY_AUTH_ERROR — это ключ APNs, наш токен исправен.
                    if (! str_contains($response->body(), 'THIRD_PARTY_AUTH_ERROR')) {
                        Cache::forget($this->tokenCacheKey($credentials));
                    }
                } elseif (str_contains($response->body(), 'UNREGISTERED')) {
                    // Приложение удалено или токен сменился: больше на него не шлём.
                    // Условие по токену — чтобы не стереть уже обновлённый.
                    User::query()
                        ->whereKey($user->id)
                        ->where('fcm_token', $user->fcm_token)
                        ->update(['fcm_token' => null]);
                }
            }
        } catch (ConnectionException $e) {
            Log::warning('push.fcm_unreachable', ['user_id' => $user->id, 'error' => $e->getMessage()]);

            throw $e;
        } catch (Throwable $e) {
            Log::warning('push.fcm_error', ['user_id' => $user->id, 'error' => $e->getMessage()]);

            throw $e;
        }

        if ($retryStatus !== null) {
            throw new RuntimeException("FCM не принял push: HTTP {$retryStatus}.");
        }
    }

    /**
     * @return array{client_email: string, private_key: string}|null
     */
    private function loadCredentials(?string $path): ?array
    {
        if ($path === null || ! is_readable($path)) {
            return null;
        }

        $json = json_decode((string) file_get_contents($path), true);

        if (! is_array($json) || empty($json['client_email']) || empty($json['private_key'])) {
            return null;
        }

        return ['client_email' => $json['client_email'], 'private_key' => $json['private_key']];
    }

    /**
     * OAuth2 access token по service-account JWT (RS256). Кэш ~55 минут.
     *
     * @param  array{client_email: string, private_key: string}  $credentials
     */
    private function accessToken(array $credentials): string
    {
        return Cache::remember($this->tokenCacheKey($credentials), 3300, function () use ($credentials): string {
            $now = time();

            $header = $this->base64Url((string) json_encode(['alg' => 'RS256', 'typ' => 'JWT']));
            $claims = $this->base64Url((string) json_encode([
                'iss' => $credentials['client_email'],
                'scope' => self::SCOPE,
                'aud' => self::TOKEN_URL,
                'iat' => $now,
                'exp' => $now + 3600,
            ]));

            $signature = '';
            $signed = openssl_sign(
                "{$header}.{$claims}",
                $signature,
                $credentials['private_key'],
                OPENSSL_ALGO_SHA256,
            );

            if (! $signed) {
                throw new RuntimeException('FCM JWT signing failed (openssl).');
            }

            $jwt = "{$header}.{$claims}.".$this->base64Url($signature);

            $response = Http::asForm()->timeout(self::TIMEOUT_SECONDS)->post(self::TOKEN_URL, [
                'grant_type' => 'urn:ietf:params:oauth:grant-type:jwt-bearer',
                'assertion' => $jwt,
            ]);

            if (! $response->successful() || ! $response->json('access_token')) {
                // Тело ответа не пишем: в нём может быть токен. Только статус и код.
                $error = $response->json('error');
                $code = is_string($error) && preg_match('/\A[a-z_]{1,40}\z/', $error) === 1 ? $error : 'unknown';

                throw new RuntimeException("FCM oauth2 token request failed: HTTP {$response->status()} ({$code}).");
            }

            return (string) $response->json('access_token');
        });
    }

    /**
     * @param  array{client_email: string, private_key: string}  $credentials
     */
    private function tokenCacheKey(array $credentials): string
    {
        return 'push.fcm.access_token:'.md5($credentials['client_email']);
    }

    private function base64Url(string $value): string
    {
        return rtrim(strtr(base64_encode($value), '+/', '-_'), '=');
    }
}
