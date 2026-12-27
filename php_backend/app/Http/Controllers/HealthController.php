<?php

declare(strict_types=1);

namespace App\Http\Controllers;

use App\Support\Health\Heartbeat;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Log;
use Illuminate\Support\Facades\Queue;
use Illuminate\Support\Facades\RateLimiter;
use Illuminate\Support\Facades\Redis;
use Illuminate\Support\Facades\Storage;
use Illuminate\Support\Str;
use RuntimeException;
use Throwable;

/**
 * Публичная проверка живости сервиса и его зависимостей.
 *
 * Эндпоинт вне группы 'api': без сессии и без глобального лимита — мониторинг
 * не должен съедать квоту API и не должен зависеть от хранилища сессий.
 * Свой лимит на IP — в самом контроллере.
 * Laravel отдаёт свой /up (bootstrap/app.php → withRouting(health: '/up')) —
 * он проверяет только «процесс отвечает», /health дополнительно проверяет
 * зависимости.
 *
 * В ответе только имена проверок и «ok»/«fail»: ни версий, ни путей, ни DSN,
 * ни текстов исключений, ни хостов. Детали падения — в логах.
 */
class HealthController extends Controller
{
    /** Диск публичных медиа (фото мастеров, аватары, вложения чата). */
    private const MEDIA_DISK = 'public_media';

    /**
     * Зависимости, без которых сервис не может работать: их падение означает
     * «degraded» (503).
     */
    private const CRITICAL_CHECKS = ['database', 'cache'];

    /**
     * Сбой виден в статусе («degraded»), но код остаётся 200: каталог и
     * заказы без хранилища и фоновых процессов работают, перезапуск
     * контейнера API их не починит.
     */
    private const DEGRADING_CHECKS = ['storage', 'worker', 'scheduler'];

    public function __invoke(Request $request): JsonResponse
    {
        if ($this->tooManyRequests($request)) {
            return response()->json(['message' => 'Слишком много запросов.'], 429, ['Retry-After' => '60']);
        }

        $checks = [
            'database' => $this->probe('database', $this->checkDatabase(...)),
            'cache' => $this->probe('cache', $this->checkCache(...)),
            'storage' => $this->probe('storage', $this->checkStorage(...)),
            'queue' => $this->probe('queue', $this->checkQueue(...)),
            'worker' => $this->probe('worker', fn () => $this->checkHeartbeat(Heartbeat::WORKER)),
            'scheduler' => $this->probe('scheduler', fn () => $this->checkHeartbeat(Heartbeat::SCHEDULER)),
        ];

        $failed = array_keys($checks, 'fail', true);
        $critical = array_intersect($failed, self::CRITICAL_CHECKS) !== [];
        $degraded = $critical || array_intersect($failed, self::DEGRADING_CHECKS) !== [];

        return response()->json([
            'data' => [
                'status' => $degraded ? 'degraded' : 'ok',
                'checks' => $checks,
            ],
        ], $critical ? 503 : 200);
    }

    /**
     * Лимит на IP. Не middleware throttle: счётчик живёт в кэше, и при его
     * падении эндпоинт отвечал бы 500 вместо отчёта «cache: fail».
     */
    private function tooManyRequests(Request $request): bool
    {
        return (bool) rescue(function () use ($request): bool {
            $key = 'health:'.$request->ip();
            $max = (int) config('profi.rate_limits.health_per_minute', 60);

            if (RateLimiter::tooManyAttempts($key, $max)) {
                return true;
            }

            RateLimiter::hit($key, 60);

            return false;
        }, false, false);
    }

    /**
     * Проверка без утечки деталей: наружу уходит только «ok»/«fail».
     *
     * В лог пишем имя проверки и класс исключения — без текста сообщения:
     * в тексте могут быть DSN, хосты и пути.
     */
    private function probe(string $name, callable $check): string
    {
        try {
            $check();

            return 'ok';
        } catch (Throwable $e) {
            Log::warning('Health check failed', [
                'check' => $name,
                'exception' => $e::class,
            ]);

            return 'fail';
        }
    }

    /**
     * БД отвечает на простейший запрос.
     */
    private function checkDatabase(): void
    {
        DB::select('select 1');
    }

    /**
     * Кэш пишет и читает служебный ключ.
     *
     * Ключ с случайным суффиксом и коротким TTL: боевые ключи не задеваются,
     * мусор не остаётся.
     */
    private function checkCache(): void
    {
        $key = 'health:check:'.Str::random(16);

        Cache::put($key, 'ok', 10);

        $value = Cache::get($key);

        Cache::forget($key);

        if ($value !== 'ok') {
            throw new RuntimeException('Кэш вернул неожиданное значение.');
        }
    }

    /**
     * Диск публичных медиа сконфигурирован и доступен.
     *
     * Файлы не пишем: проверяем только чтением по заведомо отсутствующему
     * ключу. Для удалённого диска (S3) конфиг ставит 'throw' => false, и
     * Laravel глотает сетевую ошибку — exists() на недоступном бакете вернул бы
     * «файла нет». Поэтому для удалённого драйвера собираем адаптер с
     * throw = true: недоступность приходит исключением, а не «false».
     */
    private function checkStorage(): void
    {
        $config = config('filesystems.disks.'.self::MEDIA_DISK);

        if (! is_array($config) || ($config['driver'] ?? '') === '') {
            throw new RuntimeException('Диск публичных медиа не сконфигурирован.');
        }

        $driver = (string) $config['driver'];

        if ($driver === 'local') {
            $root = (string) ($config['root'] ?? '');

            if ($root === '' || ! is_dir($root) || ! is_readable($root)) {
                throw new RuntimeException('Каталог диска публичных медиа недоступен.');
            }

            $disk = Storage::disk(self::MEDIA_DISK);
        } else {
            $config['throw'] = true;
            // Короткие таймауты и без ретраев: зависшее хранилище не должно
            // держать воркер и мониторинг десятками секунд.
            $config['http'] = ['connect_timeout' => 2, 'timeout' => 3];
            $config['retries'] = 0;

            $disk = Storage::build($config);
        }

        // Read-only проба: ключ заведомо отсутствующий, файлы не создаются.
        $disk->fileExists('health-check/'.Str::random(24).'.tmp');
    }

    /**
     * Фоновый процесс недавно отмечался. «queue: ok» значит лишь, что Redis
     * отвечает: воркер при этом может стоять.
     */
    private function checkHeartbeat(string $process): void
    {
        if (! Heartbeat::isFresh($process)) {
            throw new RuntimeException("Процесс {$process} давно не отмечался.");
        }
    }

    /**
     * Соединение очереди доступно.
     *
     * Задачи в очередь не ставим: для redis проверяем сам пинг, для database —
     * простейший запрос к его БД, для остальных драйверов — что соединение
     * собирается, а драйвер известен.
     */
    private function checkQueue(): void
    {
        $connection = (string) config('queue.default');
        $config = config('queue.connections.'.$connection);

        if (! is_array($config) || ($config['driver'] ?? '') === '') {
            throw new RuntimeException('Соединение очереди не сконфигурировано.');
        }

        $driver = (string) $config['driver'];

        if ($driver === 'redis') {
            Redis::connection($config['connection'] ?? 'default')->ping();

            return;
        }

        if ($driver === 'database') {
            DB::connection($config['connection'] ?? null)->select('select 1');

            return;
        }

        Queue::connection($connection);
    }
}
