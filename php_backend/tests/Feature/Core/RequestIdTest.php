<?php

declare(strict_types=1);

use Illuminate\Support\Facades\Log;
use Illuminate\Support\Facades\Route;
use Illuminate\Support\Str;

/*
| X-Request-Id: идентификатор запроса в ответе и в лог-контексте.
|
| Клиент может прислать свой id — он пробрасывается без изменений, чтобы
| пользователь назвал его в поддержке. Невалидный (пробелы, кириллица, длина
| вне 8–64) заменяется сгенерированным UUID v7: мусорный заголовок не должен
| попасть в логи и в ответ.
*/

it('returns a uuid request id in the response header', function (): void {
    $response = $this->getJson('/api/v1/catalog/categories');

    $id = $response->headers->get('X-Request-Id');

    expect($id)->toBeString()
        ->and(Str::isUuid((string) $id))->toBeTrue()
        ->and(substr((string) $id, 14, 1))->toBe('7', 'Сгенерированный id должен быть UUID v7');
});

it('keeps a valid client request id', function (): void {
    $clientId = 'client-trace-0001';

    $this->withHeaders(['X-Request-Id' => $clientId])
        ->getJson('/api/v1/catalog/categories')
        ->assertHeader('X-Request-Id', $clientId);
});

it('replaces an invalid client request id with a generated uuid', function (string $invalid): void {
    $response = $this->withHeaders(['X-Request-Id' => $invalid])
        ->getJson('/api/v1/catalog/categories');

    $id = $response->headers->get('X-Request-Id');

    expect($id)->toBeString()
        ->and($id)->not->toBe($invalid)
        ->and(Str::isUuid((string) $id))->toBeTrue();
})->with([
    'пробелы' => 'bad id with spaces',
    'кириллица' => 'идентификатор-запроса',
    'длиннее 64 символов' => str_repeat('a', 65),
    'короче 8 символов' => 'short',
]);

it('puts the request id into the log context', function (): void {
    Log::spy();

    $response = $this->getJson('/api/v1/catalog/categories');

    $id = $response->headers->get('X-Request-Id');

    Log::shouldHaveReceived('withContext')
        ->with(['request_id' => $id]);
});

it('exposes the request id in the 5xx error body', function (): void {
    Route::get('/__test/boom', fn () => abort(500));

    $response = $this->getJson('/__test/boom');

    $response->assertStatus(500);

    $id = $response->headers->get('X-Request-Id');
    $payload = $response->json();

    expect($payload)->toHaveKey('request_id')
        ->and($payload['request_id'])->toBe($id)
        // Формат ошибки прежний: {"message", "errors"} + request_id.
        ->and($payload)->toHaveKey('message')
        ->and($payload)->toHaveKey('errors');
});

it('does not add the request id to 4xx error bodies', function (): void {
    Route::get('/__test/missing', fn () => abort(404));

    $response = $this->getJson('/__test/missing');

    $response->assertStatus(404);

    // Заголовок есть, а в теле 4xx поле не добавляется — чтобы не шуметь.
    expect($response->headers->get('X-Request-Id'))->toBeString()
        ->and($response->json())->not->toHaveKey('request_id');
});

it('adds security headers to api responses', function (): void {
    $response = $this->getJson('/api/v1/catalog/categories');

    $response->assertHeader('X-Content-Type-Options', 'nosniff')
        ->assertHeader('Referrer-Policy', 'no-referrer')
        ->assertHeader('X-Frame-Options', 'DENY')
        ->assertHeader('Permissions-Policy', 'camera=(), microphone=(), geolocation=()');
});

it('adds hsts only for secure requests', function (): void {
    // Схему задаём ЯВНО (http://), а не относительным путём: тестовый клиент
    // достраивает относительный URL из config('app.url'), а в CI там
    // https://api.profi.tj — и HTTP-запрос неожиданно становился secure.
    $this->getJson('http://localhost/api/v1/catalog/categories')
        ->assertHeaderMissing('Strict-Transport-Security');

    // HTTPS-запрос (схема в URL — Symfony выставляет HTTPS=on сам).
    $this->getJson('https://localhost/api/v1/catalog/categories')
        ->assertHeader('Strict-Transport-Security', 'max-age=31536000; includeSubDomains');
});
