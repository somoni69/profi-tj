<?php

declare(strict_types=1);

namespace App\Modules\Verification\Listeners;

use App\Modules\Auth\Models\User;
use App\Modules\Verification\Services\PassportVerificationService;
use Illuminate\Contracts\Queue\ShouldQueue;

/**
 * Listener события App\Modules\Auth\Events\AccountDeleted (модуль Auth, агент B).
 *
 * Удаляет KYC-фото из private_kyc и обнуляет ключи в passport_verifications
 * (запись остаётся как история модерации — анонимизирована).
 *
 * ShouldQueue (аудит M14): сбой хранилища не должен оставлять фото удалённого
 * аккаунта в бакете навсегда — очередь ретраит, а не теряет событие.
 *
 * Идемпотентность (аудит B-L8): listener безопасен при повторной доставке
 * события AccountDeleted (ретрай очереди, повторный вызов сервиса) — фото
 * удаляются один раз (в БД ключи уже null), повтор ничего не ломает
 * и не теряет данные.
 *
 * Событие B ещё может быть в разработке, поэтому handle() без type-hint:
 * поддерживает объект с ->user (User) / ->userId (string), а также
 * array-payload ['userId' => ...] / ['user_id' => ...] / ['user' => User|string].
 */
class DeleteKycPhotosOnAccountDeleted implements ShouldQueue
{
    public int $tries = 3;

    /** @var list<int> */
    public array $backoff = [30, 120];

    public function __construct(
        private readonly PassportVerificationService $verifications,
    ) {}

    public function handle(mixed $event): void
    {
        $userId = $this->extractUserId($event);

        if ($userId === null) {
            return;
        }

        $this->verifications->anonymizeFor($userId);
    }

    private function extractUserId(mixed $event): ?string
    {
        if (is_array($event)) {
            $candidate = $event['userId'] ?? $event['user_id'] ?? $event['user'] ?? null;
        } elseif (is_object($event)) {
            $candidate = $event->userId ?? $event->user_id ?? $event->user ?? null;
        } else {
            $candidate = is_string($event) ? $event : null;
        }

        if ($candidate instanceof User) {
            return $candidate->id;
        }

        return is_string($candidate) && $candidate !== '' ? $candidate : null;
    }
}
