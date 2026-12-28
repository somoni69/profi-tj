<?php

declare(strict_types=1);

namespace App\Support\Queue;

/**
 * Имена приоритетных очередей. Воркер разбирает их в порядке
 * high → default → low (docker/start-worker.sh).
 *
 * Имени default здесь нет намеренно: обычные задачи не вызывают onQueue()
 * и попадают в очередь соединения по умолчанию (REDIS_QUEUE).
 *
 * Новое имя сначала добавляется в start-worker.sh и выкатывается на воркер,
 * и только потом используется в задачах: иначе их никто не заберёт.
 */
final class QueueName
{
    /** Ждёт человек или деньги: код входа, зачисление оплаты. */
    public const HIGH = 'high';

    /** Массовое и не срочное: рассылка push о новом заказе. Личные push — в default. */
    public const LOW = 'low';
}
