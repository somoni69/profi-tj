<?php

declare(strict_types=1);

namespace App\Console\Commands;

use App\Enums\AdminRole;
use App\Modules\Auth\Models\User;
use Illuminate\Console\Command;

/**
 * Выдача роли админки (аудит L9 / M15). is_admin и role не fillable —
 * только forceFill. Флаг is_admin выводится из роли в User::booted().
 */
class MakeAdminCommand extends Command
{
    protected $signature = 'profi:make-admin
        {phone : Телефон пользователя (+992XXXXXXXXX)}
        {--role=admin : Роль в админке: admin или moderator}';

    protected $description = 'Выдать пользователю роль admin или moderator';

    public function handle(): int
    {
        $role = (string) $this->option('role');

        if (! in_array($role, [AdminRole::Admin->value, AdminRole::Moderator->value], true)) {
            $this->error('Роль должна быть admin или moderator.');

            return self::FAILURE;
        }

        $user = User::query()->where('phone', $this->argument('phone'))->first();

        if ($user === null) {
            $this->error('Пользователь с таким номером не найден.');

            return self::FAILURE;
        }

        $user->forceFill(['role' => $role])->save();

        $fresh = $user->fresh();
        $this->info("Роль {$fresh->role->value} выдана: {$fresh->phone} ({$fresh->name}).");

        return self::SUCCESS;
    }
}
