<?php

declare(strict_types=1);

namespace App\Support\Geo;

use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

/**
 * Единый guard для PostGIS-колонок.
 *
 * На pgsql добавляет GEOGRAPHY(POINT, 4326) + пространственный GIST-индекс.
 * На остальных драйверах (sqlite в тестах) — no-op: приложение работает
 * через пары lat/lng decimal(10,7) и Haversine/PHP-fallback.
 */
final class GeoSchema
{
    public static function isPostgres(): bool
    {
        return Schema::getConnection()->getDriverName() === 'pgsql';
    }

    /**
     * Добавить nullable geography-колонку точки и пространственный индекс (только pgsql).
     */
    public static function addPointColumn(string $table, string $column): void
    {
        if (! self::isPostgres()) {
            return;
        }

        DB::statement(sprintf(
            'ALTER TABLE %s ADD COLUMN %s GEOGRAPHY(POINT, 4326)',
            $table,
            $column,
        ));

        DB::statement(sprintf(
            'CREATE INDEX %s_%s_gist ON %s USING GIST (%s)',
            $table,
            $column,
            $table,
            $column,
        ));
    }

    public static function dropPointColumn(string $table, string $column): void
    {
        if (! self::isPostgres()) {
            return;
        }

        DB::statement(sprintf('ALTER TABLE %s DROP COLUMN IF EXISTS %s', $table, $column));
    }
}
