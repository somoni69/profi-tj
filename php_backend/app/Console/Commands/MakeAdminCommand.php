<?php

declare(strict_types=1);

namespace App\Console\Commands;

use App\Modules\Auth\Models\User;
use Illuminate\Console\Command;

/**
 * Выдача is_admin (аудит L9): до этой команды первый вход в админку
 * требовал ручной правки БД. is_admin не fillable — только forceFill.
 */
class MakeAdminCommand extends Command
{
    protected $signature = 'profi:make-admin {phone : Телефон пользователя (+992XXXXXXXXX)}';

    protected $description = 'Выдать пользователю доступ в админку (is_admin)';

    public function handle(): int
    {
        $user = User::query()->where('phone', $this->argument('phone'))->first();

        if ($user === null) {
            $this->error('Пользователь с таким номером не найден.');

            return self::FAILURE;
        }

        $user->forceFill(['is_admin' => true])->save();

        $this->info("is_admin выдан: {$user->phone} ({$user->name}).");

        return self::SUCCESS;
    }
}