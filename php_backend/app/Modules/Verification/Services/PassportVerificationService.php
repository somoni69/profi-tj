<?php

declare(strict_types=1);

namespace App\Modules\Verification\Services;

use App\Enums\VerificationStatus;
use App\Modules\Auth\Models\User;
use App\Modules\Verification\Models\PassportVerification;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Storage;
use Illuminate\Support\Str;
use Illuminate\Validation\ValidationException;

/**
 * KYC-верификация паспорта (wave-2, агент H).
 *
 * Фото хранятся ТОЛЬКО в диске private_kyc (S3/R2). Решение approve/reject
 * принимает админка (Filament, агент E); здесь — подача и статус.
 */
class PassportVerificationService
{
    /**
     * Подача паспорта на проверку.
     * pending/approved → 422; rejected → повторная подача разрешена
     * (старые фото удаляются, запись обновляется на pending).
     */
    public function submit(User $user, UploadedFile $front, UploadedFile $selfie): PassportVerification
    {
        $existing = $this->latestFor($user);

        if ($existing !== null && $existing->status === VerificationStatus::Pending) {
            throw ValidationException::withMessages([
                'passport' => 'Документы уже на проверке.',
            ]);
        }

        if ($existing !== null && $existing->status === VerificationStatus::Approved) {
            throw ValidationException::withMessages([
                'passport' => 'Паспорт уже проверен.',
            ]);
        }

        $disk = Storage::disk('private_kyc');
        $dir = 'kyc/'.$user->id;

        $frontKey = $disk->putFileAs($dir, $front, 'passport_front_'.Str::uuid().'.'.$front->extension());
        $selfieKey = $disk->putFileAs($dir, $selfie, 'passport_selfie_'.Str::uuid().'.'.$selfie->extension());

        return DB::transaction(function () use ($user, $existing, $disk, $frontKey, $selfieKey): PassportVerification {
            if ($existing !== null) {
                // Повторная подача после rejected: старые фото убираем из бакета.
                $oldKeys = array_filter([
                    $existing->passport_front_s3_key,
                    $existing->passport_selfie_s3_key,
                ]);

                if ($oldKeys !== []) {
                    $disk->delete($oldKeys);
                }

                $existing->update([
                    'passport_front_s3_key' => $frontKey,
                    'passport_selfie_s3_key' => $selfieKey,
                    'status' => VerificationStatus::Pending,
                    'rejection_reason' => null,
                    'reviewed_by' => null,
                    'reviewed_at' => null,
                ]);

                return $existing;
            }

            return PassportVerification::query()->create([
                'user_id' => $user->id,
                'passport_front_s3_key' => $frontKey,
                'passport_selfie_s3_key' => $selfieKey,
                'status' => VerificationStatus::Pending,
            ]);
        });
    }

    /**
     * Статус проверки для GET /verification/status: none|pending|approved|rejected.
     *
     * @return array{status: string, rejection_reason?: string|null}
     */
    public function statusFor(User $user): array
    {
        $verification = $this->latestFor($user);

        if ($verification === null) {
            return ['status' => 'none'];
        }

        $data = ['status' => $verification->status->value];

        if ($verification->status === VerificationStatus::Rejected) {
            $data['rejection_reason'] = $verification->rejection_reason;
        }

        return $data;
    }

    /**
     * Анонимизация после удаления аккаунта (событие Auth AccountDeleted):
     * фото удаляются из private_kyc, ключи очищаются; запись остаётся
     * (история модерации), персональные данные больше не доступны.
     *
     * ОТКЛОНЕНИЕ: колонки passport_*_s3_key в миграции ядра NOT NULL
     * (миграции владеет агент A), поэтому ключи очищаются в '' вместо null.
     * Запрос интегратору: сделать колонки nullable отдельной миграцией.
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

        if ($keys !== []) {
            Storage::disk('private_kyc')->delete($keys);
        }

        PassportVerification::query()
            ->where('user_id', $userId)
            ->update([
                'passport_front_s3_key' => null,
                'passport_selfie_s3_key' => null,
            ]);
    }

    private function latestFor(User $user): ?PassportVerification
    {
        return PassportVerification::query()
            ->where('user_id', $user->id)
            ->orderByDesc('created_at')
            ->orderByDesc('id')
            ->first();
    }
}
