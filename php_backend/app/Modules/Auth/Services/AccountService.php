<?php

declare(strict_types=1);

namespace App\Modules\Auth\Services;

use App\Enums\UserRole;
use App\Enums\UserStatus;
use App\Modules\Auth\Events\AccountDeleted;
use App\Modules\Auth\Events\PublicProfileChanged;
use App\Modules\Auth\Events\SpecialistActivated;
use App\Modules\Auth\Jobs\FinishAccountDeletionJob;
use App\Modules\Auth\Models\User;
use Illuminate\Support\Facades\DB;
use Throwable;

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
     * @param  array{name?: string, avatar_url?: string|null}  $changes
     */
    public function updatePublicProfile(User $user, array $changes): void
    {
        DB::transaction(function () use ($user, $changes): void {
            $user->fill($changes);
            $changed = $user->isDirty(['name', 'avatar_url']);
            $user->save();

            if ($changed) {
                PublicProfileChanged::dispatch($user);
            }
        });
    }

    /**
     * Токен FCM принадлежит устройству: на нём работает тот, кто вошёл
     * последним. У прежнего владельца токен снимаем: выход без сети или
     * истёкшая сессия его не стирают, и чужие push приходили бы сюда.
     */
    public function updateFcmToken(User $user, ?string $token): void
    {
        DB::transaction(function () use ($user, $token): void {
            if ($token !== null) {
                User::query()
                    ->where('fcm_token', $token)
                    ->whereKeyNot($user->id)
                    ->update(['fcm_token' => null]);
            }

            $user->update(['fcm_token' => $token]);
        }, 3);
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
                'phone' => null,
                'login' => null,
                'password' => null,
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
        // Повторная доставка события обязана быть безопасна у listener'ов
        // (идемпотентность, B-L8).
        try {
            AccountDeleted::dispatch($user);
        } catch (Throwable $e) {
            // Listener'ы идут подряд: сбой одного обрывает остальные, а повторить
            // удаление нельзя — аккаунт уже Deleted, токены отозваны. Доделывает
            // очередь, пользователю удаление подтверждаем.
            report($e);

            // Тело без return: PendingDispatch ставит задачу в деструкторе, и он
            // должен сработать внутри rescue().
            rescue(function () use ($user): void {
                FinishAccountDeletionJob::dispatch($user->id);
            });
        }
    }
}
