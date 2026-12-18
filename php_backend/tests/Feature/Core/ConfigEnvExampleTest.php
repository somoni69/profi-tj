<?php

declare(strict_types=1);

/*
| Конфиг ↔ шаблон окружения.
|
| Ключ в config/profi.php читается из переменной окружения: если такой
| переменной нет в .env.example, на боевой машине молча подставится дефолт
| (например, другой лимит). Тест закрывает этот класс ошибок.
|
| Исключение одно: FCM_CREDENTIALS не объявляется в шаблоне — его пишет
| стартовый скрипт из FCM_CREDENTIALS_BASE64 (файл в образ не кладут).
*/

const CONFIG_ENV_EXAMPLE_ALLOWED_MISSING = ['FCM_CREDENTIALS'];

/**
 * Имена переменных, которые читает конфиг (config/profi.php).
 *
 * @return list<string>
 */
function configEnvNames(string $configSource): array
{
    preg_match_all("/env\('([A-Z0-9_]+)'/", $configSource, $matches);

    $names = array_values(array_unique($matches[1]));

    sort($names);

    return $names;
}

/**
 * Имена переменных из раздела rate_limits: их значения обязаны быть
 * в контракте (docs/api-contract.md, §Лимиты), иначе лимит не настроить.
 *
 * @return list<string>
 */
function configRateLimitEnvNames(string $configSource): array
{
    if (preg_match("/'rate_limits' => \[(.*?)\n    \],/s", $configSource, $section) !== 1) {
        return [];
    }

    return configEnvNames($section[1]);
}

it('declares every config env var in the deployment env template', function (): void {
    $configSource = file_get_contents(base_path('config/profi.php'));
    $templateSource = file_get_contents(base_path('.env.example'));

    expect($configSource)->not->toBeFalse()
        ->and($templateSource)->not->toBeFalse();

    preg_match_all('/(?m)^([A-Z0-9_]+)=/', (string) $templateSource, $matches);

    $declared = array_fill_keys($matches[1], true);

    $missing = array_values(array_diff(
        configEnvNames((string) $configSource),
        array_keys($declared),
        CONFIG_ENV_EXAMPLE_ALLOWED_MISSING,
    ));

    expect($missing)->toBeEmpty(
        "Переменные из config/profi.php, которых нет в .env.example:\n"
        .implode("\n", array_map(fn (string $name): string => '  - '.$name, $missing))
        ."\nДобавь их в .env.example (и в docs/api-contract.md, если это лимит)."
    );
});

it('documents every rate limit in the api contract', function (): void {
    $configSource = (string) file_get_contents(base_path('config/profi.php'));
    $contract = (string) file_get_contents(base_path('../docs/api-contract.md'));

    $limitVars = configRateLimitEnvNames($configSource);

    expect($limitVars)->not->toBeEmpty('Раздел rate_limits не разобран — проверка бессмысленна');

    $undocumented = array_values(array_filter(
        $limitVars,
        fn (string $name): bool => ! str_contains($contract, $name),
    ));

    expect($undocumented)->toBeEmpty(
        "Переменные лимитов, которых нет в docs/api-contract.md (§Лимиты):\n"
        .implode("\n", array_map(fn (string $name): string => '  - '.$name, $undocumented))
    );
});
