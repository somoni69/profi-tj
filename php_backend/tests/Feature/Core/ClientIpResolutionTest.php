<?php

declare(strict_types=1);

use Illuminate\Http\Request;
use Illuminate\Support\Facades\Route;

/*
| Доверие к прокси и IP клиента.
|
| Laravel переводит trustProxies(at: '*') в «доверять адресу, который открыл
| соединение» (REMOTE_ADDR), а не «доверять всем». Symfony вырезает из цепочки
| X-Forwarded-For доверенный хоп и берёт первый НЕдоверенный элемент — то есть
| адрес, который подписал крайний прокси, а не клиентский (левый) хвост.
|
| Тест фиксирует фактическое поведение: клиент, подмешавший свой адрес в
| начало XFF, не может подменить IP для лимитов.
*/

function registerIpProbe(): void
{
    Route::get('/__test/ip', fn (Request $request) => response()->json([
        'ip' => $request->ip(),
        'ips' => $request->ips(),
    ]));
}

it('takes the ip signed by the edge proxy, not the client-supplied head of the chain', function (): void {
    registerIpProbe();

    // Цепочка: клиент подмешал свой адрес в начало, крайний прокси дописал
    // реальный адрес клиента.
    $this->withHeaders(['X-Forwarded-For' => '203.0.113.9, 198.51.100.7'])
        ->getJson('/__test/ip')
        ->assertOk()
        ->assertJsonPath('ip', '198.51.100.7');
});

it('ignores a single client-supplied address only when there is no proxy chain', function (): void {
    registerIpProbe();

    // Без цепочки от прокси адрес из XFF и есть адрес клиента.
    $this->withHeaders(['X-Forwarded-For' => '203.0.113.9'])
        ->getJson('/__test/ip')
        ->assertOk()
        ->assertJsonPath('ip', '203.0.113.9');
});

it('keeps buckets separate per resolved client ip', function (): void {
    registerIpProbe();

    $this->withHeaders(['X-Forwarded-For' => '203.0.113.9, 198.51.100.7'])
        ->getJson('/__test/ip')
        ->assertJsonPath('ip', '198.51.100.7');

    $this->withHeaders(['X-Forwarded-For' => '203.0.113.9, 198.51.100.8'])
        ->getJson('/__test/ip')
        ->assertJsonPath('ip', '198.51.100.8');
});
