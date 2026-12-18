<?php

declare(strict_types=1);

namespace App\Http\Controllers;

use Illuminate\Http\JsonResponse;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Log;
use Illuminate\Support\Facades\Queue;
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
     * «degraded» (503). Остальные проверки тоже выполняются, но статус
     * остаётся «ok» — сбой хранилища или очереди не мешает отдавать каталог.
     */
    private const CRITICAL_CHECKS = ['database', 'cache'];

    public function __invoke(): JsonResponse
    {
        $checks = [
            'database' => $this->probe('database', $this->checkDatabase(...)),
            'cache' => $this->probe('cache', $this->checkCache(...)),
            'storage' => $this->probe('storage', $this->checkStorage(...)),
            'queue' => $this->probe('queue', $this->checkQueue(...)),
        ];

        $degraded = false;

        foreach (self::CRITICAL_CHECKS as $critical) {
            if (($checks[$critical] ?? 'ok') === 'fail') {
                $degraded = true;

                break;
            }
        }

        return response()->json([
            'data' => [
                'status' => $degraded ? 'degraded' : 'ok',
                'checks' => $checks,
            ],
        ], $degraded ? 503 : 200);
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
     * ключу. Для удалённого диска (S3/R2) конфиг ставит 'throw' => false, и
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

            $disk = Storage::build($config);
        }

        // Read-only проба: ключ заведомо отсутствующий, файлы не создаются.
        $disk->exists('health-check/'.Str::random(24).'.tmp');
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
