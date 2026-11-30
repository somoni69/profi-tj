<?php

declare(strict_types=1);

/**
 * Ждём PostGIS и Redis до миграций и воркера.
 * Приватный DNS Railway (*.railway.internal) иногда появляется на 1–2 секунды
 * позже контейнера приложения. Короткий sleep это не закрывает.
 */

$attempts = 30;
$pauseSeconds = 2;

$databaseUrl = getenv('DB_URL') ?: '';
$redisUrl = getenv('REDIS_URL') ?: '';

if ($databaseUrl === '' || $redisUrl === '') {
    fwrite(STDERR, "DB_URL and REDIS_URL must be set before start.\n");
    exit(1);
}

/**
 * @param array<string, mixed> $parts
 */
function decoded(array $parts, string $key): string
{
    return rawurldecode((string) ($parts[$key] ?? ''));
}

function connectPostgres(string $url): void
{
    $parts = parse_url($url);
    if (! is_array($parts) || empty($parts['host'])) {
        throw new RuntimeException('DB_URL has no host');
    }

    $query = [];
    if (! empty($parts['query'])) {
        parse_str((string) $parts['query'], $query);
    }

    $sslmode = is_string($query['sslmode'] ?? null)
        ? $query['sslmode']
        : (getenv('DB_SSLMODE') ?: 'prefer');

    $dsn = sprintf(
        'pgsql:host=%s;port=%d;dbname=%s;sslmode=%s;connect_timeout=3',
        $parts['host'],
        (int) ($parts['port'] ?? 5432),
        ltrim((string) ($parts['path'] ?? ''), '/'),
        $sslmode,
    );

    $pdo = new PDO($dsn, decoded($parts, 'user'), decoded($parts, 'pass'));
    $pdo->query('SELECT 1');
}

function pingRedis(string $url): void
{
    $parts = parse_url($url);
    if (! is_array($parts) || empty($parts['host'])) {
        throw new RuntimeException('REDIS_URL has no host');
    }

    $redis = new Redis();
    $redis->connect($parts['host'], (int) ($parts['port'] ?? 6379), 3.0);

    $user = decoded($parts, 'user');
    $pass = decoded($parts, 'pass');

    if ($user !== '' && $pass !== '') {
        $redis->auth([$user, $pass]);
    } elseif ($pass !== '') {
        $redis->auth($pass);
    }

    if ($redis->ping() === false) {
        throw new RuntimeException('redis ping failed');
    }
}

for ($i = 1; $i <= $attempts; $i++) {
    try {
        connectPostgres($databaseUrl);
        pingRedis($redisUrl);
        fwrite(STDERR, "backends ready on attempt {$i}\n");
        exit(0);
    } catch (Throwable $e) {
        fwrite(STDERR, "backends not ready ({$i}/{$attempts}): {$e->getMessage()}\n");
        if ($i === $attempts) {
            exit(1);
        }
        sleep($pauseSeconds);
    }
}
