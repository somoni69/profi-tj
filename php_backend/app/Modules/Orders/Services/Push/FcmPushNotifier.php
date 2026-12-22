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
 * Временный сбой (нет связи, 429, 5xx) пробрасывается: иначе SendPushJob считал
 * push доставленным и не повторял его. Постоянные ошибки только пишутся в лог —
 * повтор их не исправит.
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

        $transientStatus = null;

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
                    $transientStatus = $response->status();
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
        }

        if ($transientStatus !== null) {
            throw new RuntimeException("FCM временно недоступен: HTTP {$transientStatus}.");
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
        $cacheKey = 'push.fcm.access_token:'.md5($credentials['client_email']);

        return Cache::remember($cacheKey, 3300, function () use ($credentials): string {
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
                throw new RuntimeException('FCM oauth2 token request failed: '.$response->body());
            }

            return (string) $response->json('access_token');
        });
    }

    private function base64Url(string $value): string
    {
        return rtrim(strtr(base64_encode($value), '+/', '-_'), '=');
    }
}
