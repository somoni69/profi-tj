<?php

declare(strict_types=1);

use App\Support\Health\Heartbeat;
use App\Support\Health\QueueHeartbeatJob;
use Illuminate\Console\Scheduling\Schedule;

/*
| Публичный /health: проверка зависимостей без утечки деталей.
|
| Эндпоинт вне группы 'api': без сессии и без глобального лимита — мониторинг
| не должен съедать квоту API. В тестовом окружении зависимости живут внутри
| процесса: БД — SQLite :memory:, кэш — array, очередь — sync, публичные
| медиа — локальный диск (в проде S3).
*/

beforeEach(function (): void {
    // Публичные медиа в тестах лежат на локальном диске (в проде — S3).
    // Это подмена бэкенда хранилища, а не подмена результата: проверка
    // читает диск тем же кодом, что и в проде.
    config(['filesystems.disks.public_media' => [
        'driver' => 'local',
        'root' => storage_path('app/public'),
        'throw' => false,
    ]]);

    Heartbeat::beat(Heartbeat::WORKER);
    Heartbeat::beat(Heartbeat::SCHEDULER);
});

it('reports ok when every dependency is available', function (): void {
    $this->getJson('/health')
        ->assertOk()
        ->assertJsonPath('data.status', 'ok')
        ->assertJsonPath('data.checks.database', 'ok')
        ->assertJsonPath('data.checks.cache', 'ok')
        ->assertJsonPath('data.checks.storage', 'ok')
        ->assertJsonPath('data.checks.queue', 'ok')
        ->assertJsonPath('data.checks.worker', 'ok')
        ->assertJsonPath('data.checks.scheduler', 'ok');
});

it('reports degraded with 200 when a background process stops', function (string $stopped, string $alive): void {
    $this->travel(6)->minutes();
    Heartbeat::beat($alive);

    $this->getJson('/health')
        ->assertOk()
        ->assertJsonPath('data.status', 'degraded')
        ->assertJsonPath("data.checks.{$stopped}", 'fail')
        ->assertJsonPath("data.checks.{$alive}", 'ok');
})->with([
    'worker' => [Heartbeat::WORKER, Heartbeat::SCHEDULER],
    'scheduler' => [Heartbeat::SCHEDULER, Heartbeat::WORKER],
]);

it('marks the worker alive only after the queued job runs', function (): void {
    $this->travel(6)->minutes();
    expect(Heartbeat::isFresh(Heartbeat::WORKER))->toBeFalse();

    (new QueueHeartbeatJob)->handle();
    expect(Heartbeat::isFresh(Heartbeat::WORKER))->toBeTrue();
});

it('schedules heartbeats every minute', function (): void {
    $event = collect(app(Schedule::class)->events())
        ->first(fn ($event): bool => $event->description === 'health:heartbeat');

    expect($event)->not->toBeNull()
        ->and($event->expression)->toBe('* * * * *');
});

it('is public and needs no authorization', function (): void {
    // Без токена и без заголовков — эндпоинт публичный.
    $this->get('/health')
        ->assertOk()
        ->assertJsonPath('data.status', 'ok');
});

it('reports degraded with 200 when only the storage is down', function (): void {
    config(['filesystems.disks.public_media.root' => storage_path('app/health-missing-root')]);

    $this->getJson('/health')
        ->assertOk()
        ->assertJsonPath('data.status', 'degraded')
        ->assertJsonPath('data.checks.storage', 'fail');
});

it('has its own per-ip rate limit', function (): void {
    config(['profi.rate_limits.health_per_minute' => 2]);

    $this->getJson('/health')->assertOk();
    $this->getJson('/health')->assertOk();
    $this->getJson('/health')->assertStatus(429);
});

it('is not throttled by the global api limiter', function (): void {
    config(['profi.rate_limits.api_per_minute' => 1]);

    for ($i = 0; $i < 3; $i++) {
        $this->getJson('/health')->assertOk();
    }

    // Тот же лимит для группы 'api' продолжает работать.
    $this->getJson('/api/v1/catalog/categories')->assertOk();
    $this->getJson('/api/v1/catalog/categories')->assertStatus(429);
});

it('does not leak exception details, dsn or paths', function (): void {
    $body = $this->getJson('/health')->getContent();

    expect($body)->not->toContain('Exception')
        ->not->toContain('SQLSTATE')
        ->not->toContain('sqlite')
        ->not->toContain('storage/app')
        ->not->toContain(base_path());
});

it('reports degraded and returns 503 when a critical dependency is down', function (): void {
    // БД недоступна: соединение указывает на несуществующий файл в
    // несуществующем каталоге (драйвер сам файл не создаёт — падает connect).
    // Соединение отдельное, основное (на нём транзакция теста) не трогаем,
    // а после запроса убираем его из менеджера — иначе RefreshDatabase
    // споткнётся на нём при откате транзакции.
    $default = config('database.default');

    config([
        'database.default' => 'health_unavailable',
        'database.connections.health_unavailable' => [
            'driver' => 'sqlite',
            'database' => storage_path('app/health-missing/health.sqlite'),
            'prefix' => '',
            'foreign_key_constraints' => false,
        ],
    ]);

    try {
        $this->getJson('/health')
            ->assertStatus(503)
            ->assertJsonPath('data.status', 'degraded')
            ->assertJsonPath('data.checks.database', 'fail')
            // Остальные проверки всё равно выполняются и попадают в ответ.
            ->assertJsonPath('data.checks.cache', 'ok')
            ->assertJsonPath('data.checks.storage', 'ok')
            ->assertJsonPath('data.checks.queue', 'ok');
    } finally {
        config(['database.default' => $default]);

        app('db')->purge('health_unavailable');
    }
});
