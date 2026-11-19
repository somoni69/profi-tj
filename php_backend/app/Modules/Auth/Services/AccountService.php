<?php

declare(strict_types=1);

namespace App\Modules\Auth\Services;

use App\Enums\UserRole;
use App\Enums\UserStatus;
use App\Modules\Auth\Events\AccountDeleted;
use App\Modules\Auth\Events\SpecialistActivated;
use App\Modules\Auth\Models\User;
use App\Modules\Billing\Contracts\WalletServiceInterface;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

/**
 * Профильные операции аккаунта: переключение роли (первая активация мастера —
 * welcome-бонус через Billing + событие SpecialistActivated) и удаление
 * с анонимизацией (событие AccountDeleted для listeners H/D).
 */
class AccountService
{
    public function __construct(private readonly WalletServiceInterface $wallets) {}

    public function switchRole(User $user, UserRole $role): User
    {
        $user->active_role = $role;

        $firstActivation = $role === UserRole::Specialist && ! $user->is_specialist_activated;

        if ($firstActivation) {
            DB::transaction(function () use ($user): void {
                $user->is_specialist_activated = true;
                $user->save();

                $this->wallets->creditWelcomeBonus($user);
            });

            // SpecialistProfile создаёт listener агента D, не Auth.
            SpecialistActivated::dispatch($user);
        } else {
            $user->save();
        }

        return $user;
    }

    /**
     * Анонимизация + softDelete + отзыв всех токенов. Идемпотентно:
     * повторный вызов для уже удалённого аккаунта — no-op.
     */
    public function deleteAccount(User $user): void
    {
        if ($user->status === UserStatus::Deleted) {
            return;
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

        // KYC-фото и обезличивание заказов/отзывов — listeners агентов H/D.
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