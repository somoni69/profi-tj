<?php

declare(strict_types=1);

namespace App\Console\Commands;

use App\Enums\AdminRole;
use App\Modules\Auth\Models\User;
use Illuminate\Console\Command;
use Illuminate\Support\Str;
use Symfony\Component\Console\Output\OutputInterface;

/**
 * Учётка админки с логином и паролем. Пароль генерируется здесь и печатается
 * один раз: в репозитории, переменных окружения и логах приложения его нет.
 */
class AdminLoginCommand extends Command
{
    private const PASSWORD_LENGTH = 15;

    protected $signature = 'profi:admin-login
        {login : Логин (латиница, цифры, точка, дефис, подчёркивание)}
        {--name= : Имя оператора}
        {--reset : Выдать новый пароль существующему логину}';

    protected $description = 'Создать администратора с логином и паролем';

    public function handle(): int
    {
        $login = Str::lower(trim((string) $this->argument('login')));

        if (preg_match('/^[a-z0-9._-]{3,64}$/', $login) !== 1) {
            $this->error('Логин: 3–64 символа, латиница, цифры, точка, дефис, подчёркивание.');

            return self::FAILURE;
        }

        $user = User::query()->where('login', $login)->first();

        if ($user !== null && ! $this->option('reset')) {
            $this->error('Такой логин уже есть. Новый пароль: добавьте --reset.');

            return self::FAILURE;
        }

        $user ??= new User(['name' => (string) ($this->option('name') ?: $login)]);
        $password = Str::password(self::PASSWORD_LENGTH);

        $user->forceFill([
            'login' => $login,
            'password' => $password,
            'role' => AdminRole::Admin,
            'status' => 'active',
        ])->save();

        // Смена пароля закрывает все прежние сессии.
        $user->tokens()->delete();

        $this->info("Логин:  {$login}");
        // Без разметки: «\<», «\>» и «\» в конце пароля консоль приняла бы за
        // экранирование тегов и напечатала бы другой пароль.
        $this->output->writeln('Пароль: '.$password, OutputInterface::OUTPUT_RAW);
        $this->warn('Сохраните пароль сейчас: второй раз он не показывается.');

        return self::SUCCESS;
    }
}
