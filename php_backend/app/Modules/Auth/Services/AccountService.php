<?php

declare(strict_types=1);

namespace App\Modules\Auth\Services;

use App\Enums\UserRole;
use App\Enums\UserStatus;
use App\Modules\Auth\Events\AccountDeleted;
use App\Modules\Auth\Events\SpecialistActivated;
use App\Modules\Auth\Models\User;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

/**
 * Профильные операции аккаунта: переключение роли (первая активация мастера
 * ставит is_specialist_activated и шлёт SpecialistActivated) и удаление
 * с анонимизацией (событие AccountDeleted для listeners H/D).
 */
class AccountService
{
    public function switchRole(User $user, UserRole $role): User
    {
        $firstActivation = $role === UserRole::Specialist && ! $user->is_specialist_activated;

        $user->active_role = $role;
        if ($firstActivation) {
            $user->is_specialist_activated = true;
        }
        $user->save();

        if ($firstActivation) {
            // SpecialistProfile создаёт listener агента D, не Auth.
            SpecialistActivated::dispatch($user);
        }

        return $user;
    }

    /**
     * Анонимизация + softDelete + отзыв всех токенов. Идемпотентно:
     * повторный вызов для уже удалённого аккаунта — no-op (аудит B-L8).
     *
     * Статус читается из БД под блокировкой строки, поэтому повторный
     * вызов (и параллельный запрос) не выполняет анонимизацию дважды
     * и не шлёт событие AccountDeleted второй раз.
     */
    public function deleteAccount(User $user): void
    {
        $deleted = DB::transaction(function () use ($user): bool {
            // Статус читаем из БД (сырой строкой, без кастов модели) под
            // блокировкой строки: повторный вызов и параллельный запрос
            // не выполняют анонимизацию дважды.
            $status = DB::table('users')
                ->where('id', $user->id)
                ->lockForUpdate()
                ->value('status');

            if ($status === null || $status === UserStatus::Deleted->value) {
                return false;
            }

            $user->forceFill([
                'phone' => $this->anonymizedPhone($user),
                'name' => 'Удалённый аккаунт',
                'avatar_url' => null,
                'fcm_token' => null,
                'status' => UserStatus::Deleted,
            ])->save();

            $user->tokens()->delete();
            $user->delete();

            return true;
        });

        if (! $deleted) {
            return;
        }

        // KYC-фото и обезличивание заказов/отзывов — listeners агентов H/D.
        // Событие уходит один раз; повторная доставка события обязана
        // быть безопасна у listener'ов (идемпотентность, B-L8).
        AccountDeleted::dispatch($user);
    }

    /**
     * Контракт требует phone=null. Колонка users.phone пока NOT NULL
     * (миграция агента A) — до её изменения ставим детерминированный
     * tombstone, освобождающий номер для повторной регистрации.
     */
    private function anonymizedPhone(User $user): ?string
    {
        $column = collect(Schema::getColumns('users'))->firstWhere('name', 'phone');

        if (($column['nullable'] ?? false) === true) {
            return null;
        }

        return 'del:'.substr(hash('sha256', $user->id), 0, 16);
    }
}