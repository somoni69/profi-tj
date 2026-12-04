<?php

declare(strict_types=1);

namespace App\Modules\Orders\Services;

use App\Modules\Auth\Models\User;
use App\Modules\Orders\Models\IdempotencyRecord;
use Illuminate\Database\UniqueConstraintViolationException;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;
use Illuminate\Validation\ValidationException;

/**
 * Idempotency-Key для денежных POST. Запись ответа лежит в той же
 * транзакции, что и мутация: откат мутации стирает и ключ.
 *
 * Ключ уникален В ПАРЕ С ОПЕРАЦИЕЙ (B-L5c): один и тот же ключ на
 * POST /orders/{id}/bids и на POST /orders/{id}/open-contact — это две
 * разные операции, а не конфликт.
 *
 * Схема хранения:
 * - в `idempotency_key` пишется sha256('<operation>|<key>') (64 символа,
 *   влезает в varchar(80)) — скоуп по операции даёт сам ключ, поэтому
 *   текущий уникальный индекс (user_id, idempotency_key) работает как есть
 *   и менять его не нужно;
 * - в отпечаток входит имя операции (как в Billing: sha256('<operation>|<payload>')),
 *   поэтому один и тот же ключ с разным payload не считается тем же запросом;
 * - колонка `operation` (миграция интегратора) — необязательная: когда она
 *   есть, в запись пишется имя операции, иначе операция читается из ключа
 *   и отпечатка. На поведение не влияет: записи, созданные до миграции,
 *   и после неё, одинаково идемпотентны.
 */
class IdempotencyStore
{
    /** Отклик мастера на заказ. */
    public const OP_BID = 'orders.bid';

    /** Открытие контактов по отклику. */
    public const OP_OPEN_CONTACT = 'orders.open_contact';

    /**
     * Имена операций до скоупа по операции — по ним считается отпечаток
     * записей, созданных прошлой версией (чтобы они остались идемпотентными).
     *
     * @var array<string, string>
     */
    private const LEGACY_OPERATIONS = [
        self::OP_BID => 'orders.bids.store',
        self::OP_OPEN_CONTACT => 'orders.open-contact',
    ];

    /**
     * Отпечаток операции: в отпечаток входит имя операции, поэтому ключ,
     * переиспользованный на другой операции, не считается тем же запросом.
     *
     * @param  array<string, mixed>  $payload
     */
    public static function fingerprint(string $operation, array $payload): string
    {
        return hash('sha256', $operation.'|'.self::payloadJson($payload));
    }

    /**
     * @param  callable(): array{status: int, body: array<string, mixed>}  $mutate
     * @param  array<string, mixed>  $payload
     */
    public function once(User $user, ?string $key, string $operation, array $payload, callable $mutate): IdempotentCall
    {
        if ($key === null || $key === '') {
            $result = $mutate();

            return new IdempotentCall(false, $result['status'], $result['body']);
        }

        $fingerprint = self::fingerprint($operation, $payload);

        // Колонка operation появится миграцией интегратора — код работает и без неё.
        $hasOperationColumn = $this->hasOperationColumn();

        try {
            return DB::transaction(function () use ($user, $key, $operation, $payload, $fingerprint, $hasOperationColumn, $mutate): IdempotentCall {
                $existing = $this->findExisting($user, $key, $operation, $hasOperationColumn);

                if ($existing !== null) {
                    $this->assertSameFingerprint($existing, $operation, $payload, $fingerprint);

                    return new IdempotentCall(true, $existing->http_status, $existing->response_body ?? []);
                }

                $result = $mutate();

                IdempotencyRecord::query()->create(
                    $this->recordAttributes($user, $key, $operation, $fingerprint, $result, $hasOperationColumn),
                );

                return new IdempotentCall(false, $result['status'], $result['body']);
            }, 3);
        } catch (UniqueConstraintViolationException $exception) {
            // Гонка: параллельный запрос с тем же ключом уже записал строку.
            $existing = $this->findExisting($user, $key, $operation, $hasOperationColumn);

            if ($existing === null) {
                throw $exception;
            }

            $this->assertSameFingerprint($existing, $operation, $payload, $fingerprint);

            return new IdempotentCall(true, $existing->http_status, $existing->response_body ?? []);
        }
    }

    /**
     * Поиск записи по ключу в рамках операции: сначала запись текущей версии
     * (ключ = sha256(operation|key)), затем legacy-запись без скоупа (сырой ключ).
     */
    private function findExisting(User $user, string $key, string $operation, bool $hasOperationColumn): ?IdempotencyRecord
    {
        $record = IdempotencyRecord::query()
            ->where('user_id', $user->id)
            ->where('idempotency_key', self::scopedKey($operation, $key))
            ->first();

        if ($record !== null) {
            return $record;
        }

        // Legacy-записи (до скоупа по операции): сырой ключ, операции в записи нет.
        $query = IdempotencyRecord::query()
            ->where('user_id', $user->id)
            ->where('idempotency_key', $key);

        if ($hasOperationColumn) {
            $query->whereNull('operation');
        }

        return $query->first();
    }

    /**
     * @param  array{status: int, body: array<string, mixed>}  $result
     * @return array<string, mixed>
     */
    private function recordAttributes(User $user, string $key, string $operation, string $fingerprint, array $result, bool $hasOperationColumn): array
    {
        $attributes = [
            'user_id' => $user->id,
            // Скоуп по операции задаёт сам ключ хранения: sha256(operation|key).
            'idempotency_key' => self::scopedKey($operation, $key),
            'fingerprint' => $fingerprint,
            'http_status' => $result['status'],
            'response_body' => $result['body'],
            'created_at' => now(),
        ];

        // Колонка operation появится миграцией интегратора — заполняем, если есть.
        if ($hasOperationColumn) {
            $attributes['operation'] = $operation;
        }

        return $attributes;
    }

    /**
     * Отпечаток должен совпасть: тот же ключ + тот же payload той же операции —
     * повтор (replay), иначе 422. Принимаются и отпечатки прошлой версии
     * (формат json и старое имя операции) — записи, созданные до изменения,
     * остаются идемпотентными.
     *
     * @param  array<string, mixed>  $payload
     */
    private function assertSameFingerprint(IdempotencyRecord $existing, string $operation, array $payload, string $fingerprint): void
    {
        $stored = (string) $existing->fingerprint;

        $acceptable = [
            $fingerprint,
            self::legacyFingerprint($operation, $payload),
            self::legacyFingerprint(self::legacyOperation($operation), $payload),
        ];

        foreach ($acceptable as $candidate) {
            if ($stored !== '' && strlen($stored) === strlen($candidate) && hash_equals($stored, $candidate)) {
                return;
            }
        }

        throw ValidationException::withMessages([
            'Idempotency-Key' => ['Ключ уже использован с другими параметрами.'],
        ]);
    }

    /**
     * Ключ хранения, уникальный в паре с операцией.
     */
    private static function scopedKey(string $operation, string $key): string
    {
        return hash('sha256', $operation.'|'.$key);
    }

    private static function legacyOperation(string $operation): string
    {
        return self::LEGACY_OPERATIONS[$operation] ?? $operation;
    }

    /**
     * Отпечаток прошлой версии: sha256(json(operation, payload)).
     *
     * @param  array<string, mixed>  $payload
     */
    private static function legacyFingerprint(string $operation, array $payload): string
    {
        $json = (string) json_encode(
            ['operation' => $operation, 'payload' => $payload],
            JSON_UNESCAPED_UNICODE | JSON_THROW_ON_ERROR,
        );

        return hash('sha256', $json);
    }

    /**
     * @param  array<string, mixed>  $payload
     */
    private static function payloadJson(array $payload): string
    {
        return (string) json_encode($payload, JSON_UNESCAPED_UNICODE | JSON_THROW_ON_ERROR);
    }

    /**
     * Колонка operation появится миграцией интегратора — код работает и без неё.
     */
    private function hasOperationColumn(): bool
    {
        return Schema::hasColumn('idempotency_records', 'operation');
    }
}
