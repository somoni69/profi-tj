<?php

declare(strict_types=1);

namespace App\Support\Media;

use Illuminate\Bus\Queueable;
use Illuminate\Contracts\Queue\ShouldQueue;
use Illuminate\Foundation\Bus\Dispatchable;
use Illuminate\Queue\InteractsWithQueue;
use Illuminate\Support\Facades\Storage;
use RuntimeException;

/**
 * Повтор удаления файлов, которое не удалось сразу (см. StoredFiles).
 * Ключи есть только здесь: исчерпав попытки, задача остаётся в failed_jobs.
 * Повтор безопасен: удаление отсутствующего файла — не ошибка.
 */
class DeleteStoredFilesJob implements ShouldQueue
{
    use Dispatchable;
    use InteractsWithQueue;
    use Queueable;

    public int $tries = 5;

    /** @var list<int> */
    public array $backoff = [60, 300, 1800, 7200];

    public int $timeout = 30;

    /**
     * @param  list<string>  $keys
     */
    public function __construct(
        public string $disk,
        public array $keys,
    ) {}

    public function handle(): void
    {
        if (! Storage::disk($this->disk)->delete($this->keys)) {
            throw new RuntimeException("Диск {$this->disk} не удалил файлы.");
        }
    }
}
