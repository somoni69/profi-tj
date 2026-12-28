<?php

declare(strict_types=1);

namespace App\Modules\Verification\Services;

use App\Modules\Verification\Models\PassportVerification;
use Illuminate\Support\Facades\Storage;
use RuntimeException;

/**
 * Старые фото паспортов в private_kyc. Новых больше не принимаем: бейдж
 * «Проверено» выдаёт модуль Specialist за Instagram или Telegram.
 */
class PassportVerificationService
{
    /**
     * Анонимизация после удаления аккаунта (событие Auth AccountDeleted):
     * фото удаляются из private_kyc, ключи очищаются в null (колонки nullable
     * с миграции 2026_11_18_000004); запись остаётся как история модерации.
     *
     * Идемпотентна (аудит B-L8): повторный вызов (повторная доставка
     * события, ретрай очереди) ничего не удаляет заново — ключи к этому
     * моменту уже null, и обезличивание повторяется без ошибок.
     */
    public function anonymizeFor(string $userId): void
    {
        $verifications = PassportVerification::query()
            ->where('user_id', $userId)
            ->get();

        if ($verifications->isEmpty()) {
            return;
        }

        $keys = $verifications
            ->flatMap(fn (PassportVerification $v): array => [
                $v->passport_front_s3_key,
                $v->passport_selfie_s3_key,
            ])
            ->filter()
            ->unique()
            ->values()
            ->all();

        if ($keys === []) {
            // Повторная доставка: ключи уже null — не пишем повторно,
            // иначе update бампит updated_at и «идемпотентность» видна
            // только в пределах одной секунды (flaky-тест B-L8).
            return;
        }

        // Диск настроен с throw = false: отказ бакета приходит как false. Ключи
        // стираем только после настоящего удаления, иначе фото паспорта уже
        // никто не найдёт. Исключение нужно очереди: по нему она повторит.
        if (! Storage::disk('private_kyc')->delete($keys)) {
            throw new RuntimeException('private_kyc не удалил фото удалённого аккаунта.');
        }

        PassportVerification::query()
            ->where('user_id', $userId)
            ->update([
                'passport_front_s3_key' => null,
                'passport_selfie_s3_key' => null,
            ]);
    }
}
