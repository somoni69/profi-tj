<?php

declare(strict_types=1);

namespace App\Modules\Verification\Services;

use App\Enums\VerificationStatus;
use App\Modules\Auth\Models\User;
use App\Modules\Verification\Models\PassportVerification;
use App\Support\Media\StoredFiles;
use Illuminate\Database\UniqueConstraintViolationException;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Storage;
use Illuminate\Support\Str;
use Illuminate\Validation\ValidationException;
use RuntimeException;

/**
 * KYC-верификация паспорта (wave-2, агент H).
 *
 * Фото хранятся ТОЛЬКО в диске private_kyc (S3). Решение approve/reject
 * принимает админка (Filament, агент E); здесь — подача и статус.
 */
class PassportVerificationService
{
    /**
     * Whitelist расширений KYC-файлов. Имя файла приходит от клиента и может
     * быть любым (.php, .svg), поэтому расширение выводится ТОЛЬКО из mime-типа
     * содержимого (аудит B-M11). Всё, что не jpeg/png, — отклоняем.
     */
    private const EXTENSION_BY_MIME = [
        'image/jpeg' => 'jpg',
        'image/png' => 'png',
    ];

    /**
     * Подача паспорта на проверку.
     * pending/approved → 422; rejected → повторная подача разрешена
     * (старые фото удаляются, запись обновляется на pending).
     */
    public function submit(User $user, UploadedFile $front, UploadedFile $selfie): PassportVerification
    {
        $existing = $this->latestFor($user);

        if ($existing !== null) {
            $this->assertCanResubmit($existing);
        }

        $disk = Storage::disk('private_kyc');
        $dir = 'kyc/'.$user->id;

        // Расширение — по mime-типу содержимого, а не по имени файла клиента
        // (аудит B-M11): имя может быть .php/.svg и попасть в ключ S3.
        $frontExtension = $this->extensionFor($front);
        $selfieExtension = $this->extensionFor($selfie);

        $frontKey = $disk->putFileAs($dir, $front, 'passport_front_'.Str::uuid().'.'.$frontExtension);
        $selfieKey = $disk->putFileAs($dir, $selfie, 'passport_selfie_'.Str::uuid().'.'.$selfieExtension);

        // putFileAs возвращает false при ошибке записи (аудит M11) —
        // не сохраняем ключ '0' и не оставляем частичную загрузку.
        if ($frontKey === false || $selfieKey === false) {
            $disk->delete(array_filter([$frontKey, $selfieKey]));

            throw ValidationException::withMessages([
                'passport' => 'Не удалось сохранить фото. Попробуйте ещё раз.',
            ]);
        }

        /** @var list<string> $oldKeys */
        $oldKeys = [];

        try {
            $result = DB::transaction(function () use ($user, $existing, $frontKey, $selfieKey, &$oldKeys): PassportVerification {
                if ($existing !== null) {
                    // Повторная проверка под блокировкой: параллельная подача
                    // могла уже записать свои фото. Перезаписав её ключи, мы
                    // оставили бы те фото в бакете навсегда.
                    $existing = PassportVerification::query()->whereKey($existing->id)->lockForUpdate()->firstOrFail();
                    $this->assertCanResubmit($existing);

                    $oldKeys = array_values(array_filter([
                        $existing->passport_front_s3_key,
                        $existing->passport_selfie_s3_key,
                    ]));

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
        } catch (UniqueConstraintViolationException $e) {
            // Параллельная подача создала запись первой (unique user_id).
            $disk->delete([$frontKey, $selfieKey]);

            throw ValidationException::withMessages([
                'passport' => 'Документы уже на проверке.',
            ]);
        } catch (\Throwable $e) {
            // Транзакция не прошла — новые фото не должны стать сиротами (M13).
            $disk->delete([$frontKey, $selfieKey]);

            throw $e;
        }

        // Старые фото удаляем ТОЛЬКО после коммита (аудит M13): иначе сбой
        // БД оставлял запись со ссылками на уже удалённые файлы.
        StoredFiles::delete('private_kyc', $oldKeys);

        return $result;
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

    private function assertCanResubmit(PassportVerification $verification): void
    {
        $message = match ($verification->status) {
            VerificationStatus::Pending => 'Документы уже на проверке.',
            VerificationStatus::Approved => 'Паспорт уже проверен.',
            VerificationStatus::Rejected => null,
        };

        if ($message !== null) {
            throw ValidationException::withMessages(['passport' => $message]);
        }
    }

    private function latestFor(User $user): ?PassportVerification
    {
        return PassportVerification::query()
            ->where('user_id', $user->id)
            ->orderByDesc('created_at')
            ->orderByDesc('id')
            ->first();
    }

    /**
     * Расширение файла по mime-типу (whitelist). Mime определяется по
     * СОДЕРЖИМОМУ файла, а не по имени, которое прислал клиент.
     */
    private function extensionFor(UploadedFile $file): string
    {
        $mime = strtolower(trim((string) $file->getMimeType()));
        $extension = self::EXTENSION_BY_MIME[$mime] ?? null;

        if ($extension === null) {
            throw ValidationException::withMessages([
                'passport' => 'Поддерживаются только фото в формате JPG или PNG.',
            ]);
        }

        return $extension;
    }
}
