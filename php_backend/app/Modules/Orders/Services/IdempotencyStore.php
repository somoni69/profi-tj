<?php

declare(strict_types=1);

namespace App\Modules\Orders\Services;

use App\Enums\BidStatus;
use App\Modules\Auth\Models\User;
use App\Modules\Orders\Models\IdempotencyRecord;
use App\Modules\Orders\Models\Order;
use App\Modules\Orders\Models\OrderBid;
use BackedEnum;
use Carbon\Carbon;
use Illuminate\Database\UniqueConstraintViolationException;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\ValidationException;
use Throwable;

/**
 * Idempotency-Key для денежных POST. Запись ответа лежит в той же
 * транзакции, что и мутация: откат мутации стирает и ключ.
 *
 * Ключ уникален В ПАРЕ С ОПЕРАЦИЕЙ (B-L5c): один и тот же ключ на
 * POST /orders/{id}/bids и на POST /orders/{id}/open-contact — это две
 * разные операции, а не конфликт. Тот же принцип у создания заказа:
 * orders.create не конфликтует с orders.bid.
 *
 * Схема хранения:
 * - в `idempotency_key` пишется sha256('<operation>|<key>') (64 символа,
 *   влезает в varchar(80)) — скоуп по операции даёт сам ключ, поэтому
 *   текущий уникальный индекс (user_id, idempotency_key) работает как есть
 *   и менять его не нужно;
 * - в отпечаток входит имя операции (как в Billing: sha256('<operation>|<payload>')),
 *   поэтому один и тот же ключ с разным payload не считается тем же запросом;
 * - колонка `operation` гарантированно есть после миграции
 *   2026_12_04_000003: в запись всегда пишется имя операции. Записи,
 *   созданные до миграции (operation = null), находятся legacy-lookup'ом
 *   по сырому ключу в findExisting() — но только для операций из
 *   LEGACY_OPERATIONS: у новой операции (orders.create) legacy-записей
 *   не бывает, и чужой сырой ключ не должен превращаться в 422.
 */
class IdempotencyStore
{
    /** Отклик мастера на заказ. */
    public const OP_BID = 'orders.bid';

    /** Открытие контактов по отклику. */
    public const OP_OPEN_CONTACT = 'orders.open_contact';

    /** Создание заказа клиентом (POST /orders). */
    public const OP_ORDER_CREATE = 'orders.create';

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
     * Канонический отпечаток создания заказа: СМЫСЛ заказа, без фото.
     *
     * Фото в отпечаток не входят намеренно: это бинарные файлы, их
     * содержимое не сравнимо, а повторная загрузка при replay всё равно
     * не происходит (мутация не выполняется).
     *
     * Значения нормализованы к тому виду, в котором они попадут в БД,
     * поэтому «10» и «10.00» (бюджет), «38.5598» и 38.5598 (координаты),
     * два формата одной даты — это один и тот же заказ, а отпечатки
     * совпадают. Иначе клиент с тем же ключом получил бы 422 вместо
     * повтора того же заказа.
     *
     * @param  array<string, mixed>  $attributes
     * @return array<string, mixed>
     */
    public static function orderCreatePayload(array $attributes): array
    {
        return [
            'category_id' => self::scalar($attributes['category_id'] ?? null),
            'city_id' => self::scalar($attributes['city_id'] ?? null),
            'district_id' => self::scalar($attributes['district_id'] ?? null),
            'title' => (string) ($attributes['title'] ?? ''),
            'description' => (string) ($attributes['description'] ?? ''),
            'budget_tjs' => self::money($attributes['budget_tjs'] ?? null),
            'address_text' => self::nullableText($attributes['address_text'] ?? null),
            'latitude' => self::coordinate($attributes['latitude'] ?? null),
            'longitude' => self::coordinate($attributes['longitude'] ?? null),
            'desired_date' => self::date($attributes['desired_date'] ?? null),
            'urgency' => self::enumValue($attributes['urgency'] ?? null),
        ];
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

        try {
            return DB::transaction(function () use ($user, $key, $operation, $payload, $fingerprint, $mutate): IdempotentCall {
                $existing = $this->findExisting($user, $key, $operation);

                if ($existing !== null) {
                    $this->assertSameFingerprint($existing, $operation, $payload, $fingerprint);

                    return new IdempotentCall(true, $existing->http_status, $existing->response_body ?? []);
                }

                $result = $mutate();

                IdempotencyRecord::query()->create(
                    $this->recordAttributes($user, $key, $operation, $fingerprint, $result),
                );

                return new IdempotentCall(false, $result['status'], $result['body']);
            }, 3);
        } catch (UniqueConstraintViolationException $exception) {
            // Гонка: параллельный запрос с тем же ключом уже записал строку.
            $existing = $this->findExisting($user, $key, $operation);

            if ($existing === null) {
                throw $exception;
            }

            $this->assertSameFingerprint($existing, $operation, $payload, $fingerprint);

            return new IdempotentCall(true, $existing->http_status, $existing->response_body ?? []);
        } catch (ValidationException $exception) {
            // Та же гонка, но проигравший дождался блокировки и упал на
            // бизнес-проверке («вы уже откликнулись»): транзакция откатилась,
            // а запись победителя уже есть — это повтор. Нет записи — ошибка
            // настоящая.
            $existing = $this->findExisting($user, $key, $operation);

            if ($existing === null) {
                throw $exception;
            }

            $this->assertSameFingerprint($existing, $operation, $payload, $fingerprint);

            return new IdempotentCall(true, $existing->http_status, $existing->response_body ?? []);
        }
    }

    /**
     * Стереть сохранённые ответы с данными удалённого аккаунта: его собственные
     * (телефон, адрес и координаты заказа, текст отклика) и ответы open-contact
     * его клиентов — в них телефон мастера.
     *
     * Второго списания это не открывает: по открытому контакту защищают статус
     * отклика и строка ledger, а не эта запись.
     */
    public function forgetDeletedAccount(string $userId): void
    {
        IdempotencyRecord::query()->where('user_id', $userId)->delete();

        $openedBids = OrderBid::query()
            ->where('specialist_id', $userId)
            ->whereIn('status', [BidStatus::ContactsExchanged, BidStatus::Accepted]);

        $clientIds = Order::query()
            ->whereIn('id', (clone $openedBids)->select('order_id'))
            ->select('client_id');

        // Id списком, а не подзапросом: на PostgreSQL text из json не
        // сравнивается с uuid-колонкой.
        foreach ($openedBids->pluck('id')->chunk(500) as $bidIds) {
            IdempotencyRecord::query()
                ->whereIn('user_id', $clientIds)
                ->whereIn('response_body->data->id', $bidIds->values()->all())
                ->delete();
        }
    }

    /**
     * Поиск записи по ключу в рамках операции: сначала запись текущей версии
     * (ключ = sha256(operation|key)), затем legacy-запись без скоупа (сырой ключ).
     *
     * Legacy-lookup применяется только к операциям из LEGACY_OPERATIONS:
     * записи без имени операции существуют лишь для них. Для новой
     * операции (orders.create) сырой ключ из чужой legacy-записи (например,
     * старого отклика) — не конфликт: операции разные, а 422 «ключ уже
     * использован» был бы ложным.
     */
    private function findExisting(User $user, string $key, string $operation): ?IdempotencyRecord
    {
        $record = IdempotencyRecord::query()
            ->where('user_id', $user->id)
            ->where('idempotency_key', self::scopedKey($operation, $key))
            ->first();

        if ($record !== null) {
            return $record;
        }

        if (! isset(self::LEGACY_OPERATIONS[$operation])) {
            return null;
        }

        // Legacy-записи (до скоупа по операции): сырой ключ, операции в записи нет.
        return IdempotencyRecord::query()
            ->where('user_id', $user->id)
            ->where('idempotency_key', $key)
            ->whereNull('operation')
            ->first();
    }

    /**
     * @param  array{status: int, body: array<string, mixed>}  $result
     * @return array<string, mixed>
     */
    private function recordAttributes(User $user, string $key, string $operation, string $fingerprint, array $result): array
    {
        return [
            'user_id' => $user->id,
            // Скоуп по операции задаёт сам ключ хранения: sha256(operation|key).
            'idempotency_key' => self::scopedKey($operation, $key),
            'operation' => $operation,
            'fingerprint' => $fingerprint,
            'http_status' => $result['status'],
            'response_body' => $result['body'],
            'created_at' => now(),
        ];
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
     * Строка-идентификатор (uuid slug и т.п.): пустое значение → null.
     */
    private static function scalar(mixed $value): ?string
    {
        if ($value === null) {
            return null;
        }

        $value = (string) $value;

        return $value === '' ? null : $value;
    }

    /**
     * Текст: пустая строка и null — одно и то же (в БД тоже null).
     */
    private static function nullableText(mixed $value): ?string
    {
        return self::scalar($value);
    }

    /**
     * Деньги: две цифры после запятой, как в колонке decimal(10,2).
     * «10» и «10.00» — одно и то же значение.
     */
    private static function money(mixed $value): ?string
    {
        if ($value === null || $value === '') {
            return null;
        }

        return number_format((float) $value, 2, '.', '');
    }

    /**
     * Координата: семь знаков, как в колонке decimal(10,7).
     */
    private static function coordinate(mixed $value): ?string
    {
        if ($value === null || $value === '') {
            return null;
        }

        $normalized = rtrim(rtrim(number_format((float) $value, 7, '.', ''), '0'), '.');

        return $normalized === '-0' ? '0' : $normalized;
    }

    /**
     * Дата: приводится к тому виду, в котором лежит в БД (Y-m-d H:i:s
     * в часовом поясе приложения). Разные записи одного момента —
     * один и тот же заказ.
     */
    private static function date(mixed $value): ?string
    {
        if ($value === null || $value === '') {
            return null;
        }

        try {
            return Carbon::parse((string) $value)->format('Y-m-d H:i:s');
        } catch (Throwable) {
            return (string) $value;
        }
    }

    /**
     * Значение enum (urgency): берём его value, а не сам объект.
     */
    private static function enumValue(mixed $value): ?string
    {
        if ($value instanceof BackedEnum) {
            return (string) $value->value;
        }

        return self::scalar($value);
    }
}
