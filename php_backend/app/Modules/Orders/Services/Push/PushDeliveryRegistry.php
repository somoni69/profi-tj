<?php

declare(strict_types=1);

namespace App\Modules\Orders\Services\Push;

use App\Modules\Auth\Models\User;
use App\Modules\Orders\Models\PushDelivery;
use App\Support\Database\Savepoint;
use Illuminate\Database\UniqueConstraintViolationException;

/**
 * Реестр доставок push: захват (claim) доставки по dedupe_key.
 *
 * Смысл: джобы уведомлений ретраятся (tries/backoff), и повторный запуск
 * не должен слать второе уведомление. Claim отвечает на вопрос «можно ли
 * отправлять?»:
 *
 * - строки нет — создаём pending, attempts = 1, отправка разрешена;
 * - status = sent — push уже доставлен, отправка запрещена (false);
 * - status = pending — прошлый push не доставился, ретрай разрешён:
 *   увеличиваем attempts и обновляем updated_at;
 * - UniqueConstraintViolationException — гонка: параллельный воркер занял
 *   ключ, перечитываем строку и применяем те же правила.
 *
 * Реестр ничего не знает про содержимое push: только факт доставки.
 */
class PushDeliveryRegistry
{
    /**
     * Захват доставки. true — отправлять push, false — дубликат, пропустить.
     */
    public function claim(string $dedupeKey, User $user, string $type): bool
    {
        // Две попытки: вторая нужна, если первая упёрлась в гонку по ключу.
        for ($try = 0; $try < 2; $try++) {
            $existing = PushDelivery::query()->where('dedupe_key', $dedupeKey)->first();

            if ($existing === null) {
                try {
                    // Savepoint: конфликт уникальности не должен прерывать
                    // внешнюю транзакцию (на PostgreSQL ошибка abort'ит её, и
                    // перечитывание строки ниже получило бы 25P02).
                    Savepoint::run(fn () => PushDelivery::query()->create([
                        'dedupe_key' => $dedupeKey,
                        'user_id' => $user->id,
                        'type' => $type,
                        'status' => PushDelivery::STATUS_PENDING,
                        'attempts' => 1,
                    ]));

                    return true;
                } catch (UniqueConstraintViolationException) {
                    // Гонка: ключ занял параллельный воркер — перечитываем строку.
                    continue;
                }
            }

            if ($existing->status === PushDelivery::STATUS_SENT) {
                return false;
            }

            // pending — предыдущая попытка не доставила push, ретрай разрешён.
            $existing->forceFill(['attempts' => $existing->attempts + 1])->save();

            return true;
        }

        // Гонка не разрешилась за две попытки — считаем ключ занятым.
        return false;
    }

    /**
     * Отметить доставку выполненной. Идемпотентна: отсутствующей строки
     * не считаем ошибкой (push мог уйти, а строку уже почистили).
     */
    public function markSent(string $dedupeKey): void
    {
        $delivery = PushDelivery::query()->where('dedupe_key', $dedupeKey)->first();

        if ($delivery === null) {
            return;
        }

        $delivery->forceFill([
            'status' => PushDelivery::STATUS_SENT,
            'sent_at' => now(),
        ])->save();
    }
}
