<?php

declare(strict_types=1);

namespace App\Support\Database;

use Illuminate\Support\Facades\DB;

/**
 * Запись в savepoint внутри внешней транзакции.
 *
 * PostgreSQL после ошибки (в том числе конфликта уникальности) помечает
 * транзакцию как прерванную: любая следующая команда в ней падает с
 * SQLSTATE[25P02] «current transaction is aborted». Поэтому приём «ловим
 * UniqueConstraintViolationException и продолжаем» работает на SQLite (падает
 * только утверждение), но на PostgreSQL убивает внешнюю транзакцию — catch
 * получает 25P02 вместо исходной ошибки, и приклад отдаёт 500 вместо 422.
 *
 * Вложенная транзакция Laravel — это savepoint: откат к нему возвращает
 * внешнюю транзакцию в рабочее состояние, и catch видит исходное исключение.
 * Если внешней транзакции нет, это обычная транзакция — поведение прежнее.
 */
final class Savepoint
{
    /**
     * @template T
     *
     * @param  callable(): T  $write
     * @return T
     */
    public static function run(callable $write): mixed
    {
        return DB::transaction($write);
    }
}
