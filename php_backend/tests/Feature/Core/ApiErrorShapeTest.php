<?php

declare(strict_types=1);

use App\Modules\Auth\Models\User;
use Laravel\Sanctum\Sanctum;

/*
| Ошибки API без заголовка Accept: application/json.
*/

it('returns 401, not 500, for a guest without an Accept header', function (string $method, string $uri): void {
    $this->call($method, $uri)
        ->assertStatus(401)
        ->assertJsonStructure(['message']);
})->with([
    'me' => ['GET', '/api/v1/auth/me'],
    'my orders' => ['GET', '/api/v1/orders/my'],
    'create order' => ['POST', '/api/v1/orders'],
]);

it('does not expose internal class names in a model 404', function (): void {
    Sanctum::actingAs(User::factory()->create());

    $response = $this->get('/api/v1/orders/01999999-9999-7999-8999-999999999999');

    $response->assertNotFound()->assertJsonPath('message', 'Не найдено.');

    expect($response->getContent())->not->toContain('Modules');
});
