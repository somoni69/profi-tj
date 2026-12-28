<?php

declare(strict_types=1);

namespace App\Support\Media;

use Illuminate\Support\Facades\Log;
use Illuminate\Support\Facades\Storage;
use Throwable;

/**
 * Удаление файлов, ключи которых вызывающий код стирает из базы.
 *
 * Диски настроены с throw = false: отказ бакета приходит как false, а не
 * исключением. Без повтора файл остался бы навсегда: ссылка на него жива,
 * а в базе о нём уже ничего нет.
 */
final class StoredFiles
{
    /**
     * Удалить сейчас, при отказе хранилища — повторить через очередь.
     * Исключений не бросает: вызывающий код должен дойти до конца.
     *
     * @param  list<string>  $keys
     */
    public static function delete(string $disk, array $keys): void
    {
        if ($keys === []) {
            return;
        }

        $error = null;

        try {
            if (Storage::disk($disk)->delete($keys)) {
                return;
            }
        } catch (Throwable $exception) {
            $error = $exception::class;
        }

        Log::warning('storage could not delete files, retrying in queue', [
            'disk' => $disk,
            'files' => count($keys),
            'exception' => $error,
        ]);

        // Блок, а не стрелочная функция: PendingDispatch должен отправиться
        // внутри rescue, а не после выхода из него.
        rescue(function () use ($disk, $keys): void {
            DeleteStoredFilesJob::dispatch($disk, $keys)->delay(now()->addMinute());
        });
    }
}
