<?php

declare(strict_types=1);

use Illuminate\Routing\Route as IlluminateRoute;
use Illuminate\Support\Facades\Route;

/*
| Guard: дрейф между кодом маршрутов и документированным API-контрактом.
|
| docs/api-contract.md — единый контракт для backend / web / flutter. До §Admin JSON
| маршруты сверяли вручную (14.12.2026 — 57 роутов совпали), но после добавления
| админского раздела ручная сверка перестала быть надёжной: лишний роут в коде
| проходит мимо ревью, а удалённый из кода остаётся в контракте.
|
| Тест сверяет код и контракт машинно, в обе стороны:
|   1) каждый маршрут кода описан в контракте;
|   2) каждый маршрут контракта существует в коде.
| Третий кейс доказывает, что расчёт вообще способен ловить дрейф: подставной
| недокументированный маршрут обязан попасть в «недокументированные».
|
| В сверке участвуют маршруты префикса api/v1 и корневые служебные
| эндпоинты из API_CONTRACT_DRIFT_SERVICE_ROUTES (например /health).
|
| Нормализация (одинаковая для кода и контракта): параметры маршрута
| ({order}, {id}, {userId}) → «{}», хвостовой слеш срезается, корень «/» остаётся.
| Так /orders/{order}/bids и /orders/{id}/bids сравнимы между собой.
|
| Извлечение из контракта: бэктик-блок, начинающийся с «METHOD /…».
| Тело запроса может лежать в тех же бэктиках (`POST /orders/{id}/open-contact
| {bid_id}`) — берём только первый токен пути. Маски (`PATCH /auth/*`) пропускаем:
| это не конкретный маршрут.
*/

const API_CONTRACT_DRIFT_PREFIX = 'api/v1';

/** Методы, которые есть в контракте. HEAD добавляет Laravel, OPTIONS служебный. */
const API_CONTRACT_DRIFT_METHODS = ['GET', 'POST', 'PUT', 'PATCH', 'DELETE'];

/**
 * Корневые служебные маршруты: живут вне базового префикса `/api/v1`, но
 * документируются в том же контракте (docs/api-contract.md, §Наблюдаемость).
 *
 * Список явный: в корне приложения живут и служебные маршруты фреймворка
 * (Livewire, Sanctum CSRF, раздача `/storage`, сам Filament) — их в контракт
 * API не тащим. Новый корневой эндпоинт добавляется сюда И в контракт.
 */
const API_CONTRACT_DRIFT_SERVICE_ROUTES = ['/health'];

/**
 * Нормализация пути: параметры → «{}», хвостовой слеш срезаем, корень «/» как есть.
 */
function apiContractDriftNormalizePath(string $path): string
{
    $path = trim($path);
    $path = preg_replace('/\{[^}]*\}/', '{}', $path) ?? $path;

    if ($path !== '/' && str_ends_with($path, '/')) {
        $path = rtrim($path, '/');
    }

    return $path === '' ? '/' : $path;
}

/**
 * Ключ маршрута вида «METHOD /path»: префикс api/v1 срезается, путь нормализуется.
 */
function apiContractDriftKey(string $method, string $uri): string
{
    $uri = trim($uri);
    $prefix = API_CONTRACT_DRIFT_PREFIX;

    if ($uri === $prefix) {
        $path = '/';
    } elseif (str_starts_with($uri, $prefix.'/')) {
        $path = substr($uri, strlen($prefix));
    } else {
        $path = $uri;
    }

    // Корневые служебные маршруты не имеют префикса api/v1 — путь добавляем сами.
    if (! str_starts_with($path, '/')) {
        $path = '/'.$path;
    }

    return strtoupper($method).' '.apiContractDriftNormalizePath($path);
}

/**
 * Маршруты кода: все маршруты префикса api/v1 + корневые служебные
 * эндпоинты (например /health) в виде «METHOD /path».
 *
 * Корневые служебные маршруты отличаются от api/v1 тем, что живут вне базового
 * префикса контракта, но документируются в нём же (docs/api-contract.md,
 * §Наблюдаемость) — иначе контракт и код разъезжаются.
 */
function apiContractDriftCodeRoutes(): array
{
    $routes = [];

    foreach (Route::getRoutes()->getRoutes() as $route) {
        if (! $route instanceof IlluminateRoute) {
            continue;
        }

        $uri = $route->uri();
        $isApi = $uri === API_CONTRACT_DRIFT_PREFIX
            || str_starts_with($uri, API_CONTRACT_DRIFT_PREFIX.'/');
        $isService = in_array('/'.ltrim($uri, '/'), API_CONTRACT_DRIFT_SERVICE_ROUTES, true);

        if (! $isApi && ! $isService) {
            continue;
        }

        foreach ($route->methods() as $method) {
            if (! in_array($method, API_CONTRACT_DRIFT_METHODS, true)) {
                continue;
            }

            $key = apiContractDriftKey($method, $uri);
            $routes[$key] = $key;
        }
    }

    ksort($routes);

    return array_values($routes);
}

/**
 * Корневой служебный маршрут: не страница, не /up, не панель Filament.
 */

/**
 * Маршруты контракта: строки `METHOD /path` из docs/api-contract.md.
 */
function apiContractDriftContractRoutes(): array
{
    $file = base_path('../docs/api-contract.md');

    if (! is_file($file)) {
        throw new RuntimeException('Файл API-контракта не найден: '.$file);
    }

    $content = file_get_contents($file);

    if ($content === false) {
        throw new RuntimeException('Не удалось прочитать API-контракт: '.$file);
    }

    preg_match_all('/`((?:GET|POST|PUT|PATCH|DELETE)\s+[^`]+)`/', $content, $matches, PREG_SET_ORDER);

    $routes = [];

    foreach ($matches as $match) {
        $tokens = preg_split('/\s+/', trim($match[1])) ?: [];
        $method = strtoupper($tokens[0] ?? '');
        // Тело запроса может быть в тех же бэктиках — берём только первый токен пути.
        $path = $tokens[1] ?? '';

        if (! str_starts_with($path, '/')) {
            continue;
        }

        if (str_contains($path, '*')) {
            continue; // маска (`PATCH /auth/*`), а не конкретный маршрут
        }

        if (str_contains($path, ':') || str_contains($path, '=')) {
            continue; // это не путь API
        }

        $key = $method.' '.apiContractDriftNormalizePath($path);
        $routes[$key] = $key;
    }

    ksort($routes);

    return array_values($routes);
}

/**
 * Документированные маршруты: только машинно-читаемый контракт.
 *
 * Allowlist'а «маршрутов, описанных прозой» нет намеренно: §Admin JSON
 * перечисляет все маршруты панели строками `METHOD /path`, поэтому любой
 * маршрут кода обязан быть в контракте текстом.
 */
function apiContractDriftDocumentedRoutes(): array
{
    $routes = array_fill_keys(apiContractDriftContractRoutes(), true);

    ksort($routes);

    return array_keys($routes);
}

/**
 * Маршруты кода, которых нет в контракте.
 */
function apiContractDriftUndocumented(array $codeRoutes, array $documentedRoutes): array
{
    $diff = array_values(array_diff($codeRoutes, $documentedRoutes));
    sort($diff);

    return $diff;
}

/**
 * Маршруты контракта, которых нет в коде.
 */
function apiContractDriftMissing(array $documentedRoutes, array $codeRoutes): array
{
    $diff = array_values(array_diff($documentedRoutes, $codeRoutes));
    sort($diff);

    return $diff;
}

it('documents every api route in the api contract', function (): void {
    $codeRoutes = apiContractDriftCodeRoutes();
    $documented = apiContractDriftDocumentedRoutes();

    expect($codeRoutes)->not->toBeEmpty('Маршруты api/v1 не собраны — сверка бессмысленна');
    expect($documented)->not->toBeEmpty('Маршруты контракта не распознаны — сверка бессмысленна');

    $undocumented = apiContractDriftUndocumented($codeRoutes, $documented);

    expect($undocumented)->toBeEmpty(
        "В коде есть маршруты, которых нет в docs/api-contract.md:\n"
        .implode("\n", array_map(fn (string $route): string => '  - '.$route, $undocumented))
        ."\nДобавь их в контракт строкой `METHOD /path`."
    );
});

it('implements every route documented in the api contract', function (): void {
    $codeRoutes = apiContractDriftCodeRoutes();
    $documented = apiContractDriftDocumentedRoutes();

    $missing = apiContractDriftMissing($documented, $codeRoutes);

    expect($missing)->toBeEmpty(
        "Контракт описывает маршруты, которых нет в коде:\n"
        .implode("\n", array_map(fn (string $route): string => '  - '.$route, $missing))
        ."\nЛибо верни маршрут в код, либо убери его из docs/api-contract.md."
    );
});

it('detects an undocumented synthetic route', function (): void {
    $codeRoutes = apiContractDriftCodeRoutes();
    $documented = apiContractDriftDocumentedRoutes();

    // Тот же путь, что и в коде, но его в контракте нет.
    $probe = apiContractDriftKey('POST', API_CONTRACT_DRIFT_PREFIX.'/synthetic-drift-probe');

    expect($probe)->toBe('POST /synthetic-drift-probe');

    $withProbe = array_merge($codeRoutes, [$probe]);

    expect(apiContractDriftUndocumented($withProbe, $documented))->toContain($probe);
    expect(apiContractDriftUndocumented($codeRoutes, $documented))->not->toContain($probe);
});
