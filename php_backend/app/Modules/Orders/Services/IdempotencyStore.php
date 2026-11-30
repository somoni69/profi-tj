<?php

declare(strict_types=1);

namespace App\Modules\Orders\Services;

use App\Modules\Auth\Models\User;
use App\Modules\Orders\Models\IdempotencyRecord;
use Illuminate\Database\UniqueConstraintViolationException;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\ValidationException;

/**
 * Idempotency-Key для денежных POST. Запись ответа лежит в той же
 * транзакции, что и мутация: откат мутации стирает и ключ.
 */
class IdempotencyStore
{
    /**
     * @param  array<string, mixed>  $payload
     */
    public static function fingerprint(string $operation, array $payload): string
    {
        $json = json_encode(
            ['operation' => $operation, 'payload' => $payload],
            JSON_UNESCAPED_UNICODE | JSON_THROW_ON_ERROR,
        );

        return hash('sha256', $json);
    }

    /**
     * @param  callable(): array{status: int, body: array<string, mixed>}  $mutate
     */
    public function once(User $user, ?string $key, string $fingerprint, callable $mutate): IdempotentCall
    {
        if ($key === null || $key === '') {
            $result = $mutate();

            return new IdempotentCall(false, $result['status'], $result['body']);
        }

        try {
            return DB::transaction(function () use ($user, $key, $fingerprint, $mutate): IdempotentCall {
                $existing = IdempotencyRecord::query()
                    ->where('user_id', $user->id)
                    ->where('idempotency_key', $key)
                    ->lockForUpdate()
                    ->first();

                if ($existing !== null) {
                    $this->assertSameFingerprint($existing, $fingerprint);

                    return new IdempotentCall(true, $existing->http_status, $existing->response_body ?? []);
                }

                $result = $mutate();

                IdempotencyRecord::query()->create([
                    'user_id' => $user->id,
                    'idempotency_key' => $key,
                    'fingerprint' => $fingerprint,
                    'http_status' => $result['status'],
                    'response_body' => $result['body'],
                    'created_at' => now(),
                ]);

                return new IdempotentCall(false, $result['status'], $result['body']);
            }, 3);
        } catch (UniqueConstraintViolationException) {
            $existing = IdempotencyRecord::query()
                ->where('user_id', $user->id)
                ->where('idempotency_key', $key)
                ->firstOrFail();

            $this->assertSameFingerprint($existing, $fingerprint);

            return new IdempotentCall(true, $existing->http_status, $existing->response_body ?? []);
        }
    }

    private function assertSameFingerprint(IdempotencyRecord $existing, string $fingerprint): void
    {
        $stored = (string) $existing->fingerprint;

        if ($stored === '' || strlen($stored) !== strlen($fingerprint) || ! hash_equals($stored, $fingerprint)) {
            throw ValidationException::withMessages([
                'Idempotency-Key' => ['Ключ уже использован с другими параметрами.'],
            ]);
        }
    }
}
