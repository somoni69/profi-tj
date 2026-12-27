<?php

declare(strict_types=1);

use App\Http\Middleware\TrustedSiteClient;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Route;

/*
| Сайт на Vercel ходит в API сам. Край прокси подписывает адрес Vercel, и без
| общего секрета все гости сайта делят один лимит по IP.
*/

const SITE_KEY = 'test-site-key-0123456789';

/** Цепочка, которую видит бэкенд: последним крайний прокси дописал адрес Vercel. */
const VERCEL_CHAIN = '203.0.113.50, 76.76.21.21';

beforeEach(function (): void {
    config(['profi.site.api_key' => SITE_KEY]);

    Route::middleware('api')->get('/api/v1/__test/ip', fn (Request $request) => response()->json([
        'ip' => $request->ip(),
    ]));
});

it('uses the guest ip named by the site server', function (): void {
    $this->getJson('/api/v1/__test/ip', [
        'X-Forwarded-For' => VERCEL_CHAIN,
        TrustedSiteClient::KEY_HEADER => SITE_KEY,
        TrustedSiteClient::IP_HEADER => '198.51.100.9',
    ])->assertOk()->assertJsonPath('ip', '198.51.100.9');
});

it('ignores the named ip without a valid key', function (?string $configured, ?string $given): void {
    config(['profi.site.api_key' => $configured]);

    $this->getJson('/api/v1/__test/ip', array_filter([
        'X-Forwarded-For' => VERCEL_CHAIN,
        TrustedSiteClient::KEY_HEADER => $given,
        TrustedSiteClient::IP_HEADER => '198.51.100.9',
    ], fn (?string $value): bool => $value !== null))
        ->assertOk()
        ->assertJsonPath('ip', '76.76.21.21');
})->with([
    'неверный ключ' => [SITE_KEY, 'wrong'],
    'ключ не прислан' => [SITE_KEY, null],
    'ключ не настроен' => [null, SITE_KEY],
    'пустой ключ с обеих сторон' => ['', ''],
]);

it('ignores a malformed ip even with a valid key', function (): void {
    $this->getJson('/api/v1/__test/ip', [
        'X-Forwarded-For' => VERCEL_CHAIN,
        TrustedSiteClient::KEY_HEADER => SITE_KEY,
        TrustedSiteClient::IP_HEADER => 'not-an-ip',
    ])->assertOk()->assertJsonPath('ip', '76.76.21.21');
});

it('gives every site guest an own quota behind one Vercel address', function (): void {
    config(['profi.rate_limits.api_per_minute' => 1]);

    $headers = fn (string $ip): array => [
        'X-Forwarded-For' => VERCEL_CHAIN,
        TrustedSiteClient::KEY_HEADER => SITE_KEY,
        TrustedSiteClient::IP_HEADER => $ip,
    ];

    $this->getJson('/api/v1/__test/ip', $headers('198.51.100.1'))->assertOk();
    $this->getJson('/api/v1/__test/ip', $headers('198.51.100.1'))->assertStatus(429);
    $this->getJson('/api/v1/__test/ip', $headers('198.51.100.2'))->assertOk();
});

it('counts requests of the site server itself by a separate limit', function (): void {
    config([
        'profi.rate_limits.api_per_minute' => 1,
        'profi.rate_limits.site_per_minute' => 3,
    ]);

    $headers = ['X-Forwarded-For' => VERCEL_CHAIN, TrustedSiteClient::KEY_HEADER => SITE_KEY];

    for ($i = 0; $i < 3; $i++) {
        $this->getJson('/api/v1/__test/ip', $headers)->assertOk();
    }

    $this->getJson('/api/v1/__test/ip', $headers)->assertStatus(429);
});
