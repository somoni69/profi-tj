<?php

declare(strict_types=1);

/*
| Диагностика CI для PostgreSQL-джоба.
|
| Логи джоба GitHub Actions читать без прав админа нельзя, поэтому сводка
| падений печатается в аннотации шага: видно имя теста, класс исключения,
| первую строку сообщения и первый кадр стека из приложения.
|
| Использование: php tools/ci-failures.php build/junit.xml
*/

$path = $argv[1] ?? 'build/junit.xml';

if (! is_file($path)) {
    fwrite(STDERR, "junit-отчёт не найден: {$path}\n");

    exit(0);
}

$xml = @simplexml_load_file($path);

if ($xml === false) {
    fwrite(STDERR, "junit-отчёт не разобран: {$path}\n");

    exit(0);
}

$failures = [];

foreach ($xml->xpath('//testcase[failure or error]') ?: [] as $case) {
    $node = $case->failure ?? $case->error;
    $message = trim((string) $node);
    $lines = preg_split('/\R/', $message) ?: [];

    $name = (string) $case['name'];
    $head = trim($lines[0] ?? '');

    // PHPUnit пишет в текст падения имя теста, а потом сообщение — имя
    // убираем, чтобы не дублировать его в аннотации.
    if ($head !== '' && str_starts_with($head, $name)) {
        $head = trim(substr($head, strlen($name)));
    }

    // Первый кадр стека из приложения (не из vendor) — он показывает, где
    // именно упало: vendor-кадры одинаковы для всех тестов.
    $frame = '';

    foreach ($lines as $line) {
        if (! preg_match('/^at\s+(.+)$/', trim($line), $matches)) {
            continue;
        }

        $path = str_replace('\\', '/', $matches[1]);

        if (str_contains($path, '/app/') || str_contains($path, '/tests/')
            || str_starts_with($path, 'app/') || str_starts_with($path, 'tests/')) {
            $frame = trim($matches[1]);

            break;
        }
    }

    $failures[] = sprintf(
        '%s | %s | %s | %s%s',
        (string) $case['class'],
        $name,
        (string) $node['type'],
        mb_substr($head, 0, 220),
        $frame !== '' ? ' @ '.mb_substr($frame, 0, 140) : '',
    );
}

if ($failures === []) {
    echo "::notice::падений в junit-отчёте нет\n";

    exit(0);
}

// Аннотация GitHub не должна превышать ~64 КБ, а одна строка читается
// тяжелее всего: режем по 1000 символов на аннотацию.
$chunks = [];
$current = '';

foreach ($failures as $failure) {
    if (mb_strlen($current) + mb_strlen($failure) > 1000) {
        $chunks[] = $current;
        $current = '';
    }

    $current .= ($current !== '' ? ' ;; ' : '').$failure;
}

if ($current !== '') {
    $chunks[] = $current;
}

foreach ($chunks as $index => $chunk) {
    // В сообщении не должно быть переводов строк и последовательности «::».
    $text = str_replace(["\r", "\n", '::'], [' ', ' ', '/'], $chunk);

    echo '::error title=CI pgsql failure #'.($index + 1).'::'.$text."\n";
}

exit(0);
