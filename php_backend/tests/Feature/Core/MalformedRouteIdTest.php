<?php

declare(strict_types=1);

use App\Modules\Auth\Models\User;
use Illuminate\Support\Facades\DB;
use Laravel\Sanctum\Sanctum;

/*
| H4: не-UUID в параметре маршрута → 404, а не 500.
| На PostgreSQL сравнение uuid-колонки с невалидной строкой даёт
| SQLSTATE 22P02 (invalid_text_representation); на SQLite запрос молча
| ничего не находит, поэтому тесты проблему не видели.
*/

function malformedIdQueryBindings(): array
{
    return collect(DB::getQueryLog())
        ->flatMap(fn (array $query): array => $query['bindings'] ?? [])
        ->all();
}

it('returns 404 for a non-uuid order id on the orders routes', function (string $method, string $uri): void {
    Sanctum::actingAs(User::factory()->create());

    DB::flushQueryLog();
    DB::enableQueryLog();

    $this->json($method, $uri)->assertNotFound();

    expect(malformedIdQueryBindings())->not->toContain('not-a-uuid');
})->with([
    'show' => ['GET', '/api/v1/orders/not-a-uuid'],
    'bids index' => ['GET', '/api/v1/orders/not-a-uuid/bids'],
    'bids store' => ['POST', '/api/v1/orders/not-a-uuid/bids'],
    'bids viewed' => ['POST', '/api/v1/orders/not-a-uuid/bids/viewed'],
    'choose' => ['POST', '/api/v1/orders/not-a-uuid/choose'],
    'open-contact' => ['POST', '/api/v1/orders/not-a-uuid/open-contact'],
    'complete' => ['POST', '/api/v1/orders/not-a-uuid/complete'],
    'cancel' => ['POST', '/api/v1/orders/not-a-uuid/cancel'],
]);

it('returns 404 for a non-uuid chat id on the chat routes', function (string $method, string $uri): void {
    Sanctum::actingAs(User::factory()->create());

    DB::flushQueryLog();
    DB::enableQueryLog();

    $this->json($method, $uri)->assertNotFound();

    expect(malformedIdQueryBindings())->not->toContain('not-a-uuid');
})->with([
    'messages index' => ['GET', '/api/v1/chats/not-a-uuid/messages'],
    'messages store' => ['POST', '/api/v1/chats/not-a-uuid/messages'],
]);

it('returns 404 for a non-uuid id on the admin routes', function (string $method, string $uri): void {
    DB::flushQueryLog();
    DB::enableQueryLog();

    // Маршрут не совпал — до middleware дело не доходит, 404 вместо 401/500.
    $this->json($method, $uri)->assertNotFound();

    expect(malformedIdQueryBindings())->not->toContain('not-a-uuid');
})->with([
    'block user' => ['POST', '/api/v1/admin/users/not-a-uuid/block'],
    'unblock user' => ['POST', '/api/v1/admin/users/not-a-uuid/unblock'],
    'toggle category' => ['PATCH', '/api/v1/admin/categories/not-a-uuid'],
    'cancel order' => ['POST', '/api/v1/admin/orders/not-a-uuid/cancel'],
    'approve kyc' => ['POST', '/api/v1/admin/verifications/not-a-uuid/approve'],
    'reject kyc' => ['POST', '/api/v1/admin/verifications/not-a-uuid/reject'],
    'resolve report' => ['POST', '/api/v1/admin/reports/not-a-uuid/resolve'],
    'dismiss report' => ['POST', '/api/v1/admin/reports/not-a-uuid/dismiss'],
    'contact lead' => ['POST', '/api/v1/admin/leads/not-a-uuid/contacted'],
    'contact client request' => ['POST', '/api/v1/admin/requests/not-a-uuid/contacted'],
]);

it('still returns 404 for a well-formed but unknown uuid', function (): void {
    Sanctum::actingAs(User::factory()->create());

    $this->getJson('/api/v1/orders/01999999-9999-7999-8999-999999999999')->assertNotFound();
    $this->getJson('/api/v1/chats/01999999-9999-7999-8999-999999999999/messages')->assertNotFound();
});
