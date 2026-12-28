<?php

declare(strict_types=1);

namespace App\Modules\Auth\Jobs;

use App\Modules\Auth\Events\AccountDeleted;
use App\Modules\Auth\Models\User;
use Illuminate\Bus\Queueable;
use Illuminate\Contracts\Queue\ShouldQueue;
use Illuminate\Foundation\Bus\Dispatchable;
use Illuminate\Queue\InteractsWithQueue;
use Illuminate\Support\Facades\Log;
use Throwable;

/**
 * Доделать удаление аккаунта, если слушатель AccountDeleted упал: событие
 * уходит всем слушателям ещё раз. Повтор безопасен — они идемпотентны (B-L8).
 *
 * В задаче только id: модель в событии нужна уже удалённая (withTrashed).
 */
class FinishAccountDeletionJob implements ShouldQueue
{
    use Dispatchable;
    use InteractsWithQueue;
    use Queueable;

    public int $tries = 5;

    /** @var list<int> */
    public array $backoff = [60, 300, 1800, 7200];

    public function __construct(public string $userId) {}

    public function handle(): void
    {
        $user = User::withTrashed()->find($this->userId);

        // Живой аккаунт не обезличиваем: его могли восстановить вручную.
        if ($user === null || ! $user->trashed()) {
            return;
        }

        AccountDeleted::dispatch($user);
    }

    public function failed(Throwable $e): void
    {
        // Данные удалённого пользователя остались: нужен человек.
        Log::critical('account.deletion_incomplete', [
            'user_id' => $this->userId,
            'exception' => $e::class,
        ]);
    }
}
