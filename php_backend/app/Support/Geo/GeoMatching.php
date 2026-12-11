<?php

declare(strict_types=1);

namespace App\Support\Geo;

use Illuminate\Database\Eloquent\Builder;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Support\Facades\DB;

/**
 * Гео-матчинг мастеров и заказов.
 *
 * Нейтральный слой (app/Support/Geo): используется модулями Specialist и
 * Orders напрямую — оба они работают с географией, и обмен через
 * Contracts/DTO здесь невозможен без потери поведения.
 *
 * Два пути (guard по драйверу, как GeoSchema):
 * - pgsql: PostGIS ST_DWithin/ST_Distance по GEOGRAPHY-колонке;
 * - иначе: Haversine fallback. На SQLite регистрируется PDO-функция
 *   haversine_km() (PHP-колбэк), на прочих драйверах — SQL-формула Haversine.
 *   Дополнительно bbox-префильтр по lat/lng decimal для скорости.
 */
final class GeoMatching
{
    public const EARTH_RADIUS_KM = 6371.0;

    /**
     * Расстояние между двумя точками по формуле Haversine, км.
     */
    public static function distanceKm(float $lat1, float $lng1, float $lat2, float $lng2): float
    {
        $dLat = deg2rad($lat2 - $lat1);
        $dLng = deg2rad($lng2 - $lng1);

        $a = sin($dLat / 2) ** 2
            + cos(deg2rad($lat1)) * cos(deg2rad($lat2)) * sin($dLng / 2) ** 2;

        return 2 * self::EARTH_RADIUS_KM * asin(min(1.0, sqrt($a)));
    }

    /**
     * PHP-проверка радиуса (для матчинга в очереди). Мастер без базовой точки
     * считается доступным на уровне города (true).
     */
    public static function isWithinRadius(
        ?float $baseLat,
        ?float $baseLng,
        float $lat,
        float $lng,
        float $radiusKm,
    ): bool {
        if ($baseLat === null || $baseLng === null) {
            return true;
        }

        return self::distanceKm($baseLat, $baseLng, $lat, $lng) <= $radiusKm;
    }

    /**
     * Ограничить Eloquent-запрос радиусом и добавить select distance_km.
     * Колонки lat/lng обязательны; geography-колонка используется только на pgsql.
     *
     * @param  Builder<covariant Model>  $query
     * @return Builder<covariant Model>
     */
    public function scopeWithinRadius(
        Builder $query,
        float $lat,
        float $lng,
        float $radiusKm,
        string $latColumn,
        string $lngColumn,
        ?string $geographyColumn = null,
    ): Builder {
        $table = $query->getModel()->getTable();
        $driver = $query->getConnection()->getDriverName();

        if ($driver === 'pgsql' && $geographyColumn !== null) {
            return $query
                ->whereNotNull($geographyColumn)
                ->whereRaw(
                    "ST_DWithin({$geographyColumn}, ST_MakePoint(?, ?)::geography, ?)",
                    [$lng, $lat, $radiusKm * 1000],
                )
                ->addSelect("{$table}.*")
                ->selectRaw(
                    "ST_Distance({$geographyColumn}, ST_MakePoint(?, ?)::geography) / 1000.0 as distance_km",
                    [$lng, $lat],
                );
        }

        // Haversine fallback (sqlite в тестах, mysql и пр.).
        [$expression, $bindings] = $this->haversineExpression($query, $latColumn, $lngColumn, $lat, $lng);

        // Bbox-префильтр: дешёвое отсечение заведомо далёких строк.
        $latDelta = rad2deg($radiusKm / self::EARTH_RADIUS_KM);
        $lngDelta = rad2deg($radiusKm / self::EARTH_RADIUS_KM / max(cos(deg2rad($lat)), 0.01));

        return $query
            ->whereNotNull($latColumn)
            ->whereNotNull($lngColumn)
            ->whereBetween($latColumn, [$lat - $latDelta, $lat + $latDelta])
            ->whereBetween($lngColumn, [$lng - $lngDelta, $lng + $lngDelta])
            ->whereRaw("{$expression} <= ?", [...$bindings, $radiusKm])
            ->addSelect("{$table}.*")
            ->selectRaw("{$expression} as distance_km", $bindings);
    }

    /**
     * Ограничить запрос СОБСТВЕННЫМ радиусом каждой строки (service_radius_km).
     *
     * В отличие от scopeWithinRadius порог у каждого мастера свой, поэтому
     * радиус сравнивается построчно: COALESCE(service_radius_km, дефолт).
     * NULLIF(..., 0) повторяет семантику прежнего PHP-фильтра
     * ($profile->service_radius_km ?: $defaultRadius): нулевой радиус —
     * это «взять дефолт», а не «никого не звать».
     * Мастера БЕЗ координат не отсекаются: расстояние неизвестно, подбор
     * идёт по городу (прежняя семантика PHP-фильтра isWithinRadius(null,…)).
     *
     * @param  Builder<covariant Model>  $query
     * @return Builder<covariant Model>
     */
    public function scopeWithinOwnRadius(
        Builder $query,
        float $lat,
        float $lng,
        string $latColumn,
        string $lngColumn,
        string $radiusColumn,
        ?string $geographyColumn = null,
    ): Builder {
        $driver = $query->getConnection()->getDriverName();
        $defaultRadiusKm = (float) config('profi.geo.default_radius_km');

        if ($driver === 'pgsql' && $geographyColumn !== null) {
            return $query->where(function (Builder $q) use ($geographyColumn, $radiusColumn, $lng, $lat, $defaultRadiusKm): void {
                $q->whereNull($geographyColumn)
                    ->orWhereRaw(
                        "ST_Distance({$geographyColumn}, ST_MakePoint(?, ?)::geography) / 1000.0 <= COALESCE(NULLIF({$radiusColumn}, 0), ?)",
                        [$lng, $lat, $defaultRadiusKm],
                    );
            });
        }

        // Haversine fallback (sqlite в тестах, mysql и пр.): тот же SQL-вызов
        // с построчным порогом.
        [$expression, $bindings] = $this->haversineExpression($query, $latColumn, $lngColumn, $lat, $lng);

        return $query->where(function (Builder $q) use ($latColumn, $lngColumn, $radiusColumn, $expression, $bindings, $defaultRadiusKm): void {
            $q->whereNull($latColumn)
                ->orWhereNull($lngColumn)
                ->orWhereRaw(
                    "{$expression} <= COALESCE(NULLIF({$radiusColumn}, 0), ?)",
                    [...$bindings, $defaultRadiusKm],
                );
        });
    }

    /**
     * Синхронизировать GEOGRAPHY-колонку с парой lat/lng (только pgsql).
     * Вызывается после сохранения заказа/профиля мастера.
     */
    public function syncGeographyPoint(Model $model, string $geographyColumn, ?float $lat, ?float $lng): void
    {
        if (! GeoSchema::isPostgres()) {
            return;
        }

        $point = ($lat !== null && $lng !== null)
            ? DB::raw(sprintf('ST_SetSRID(ST_MakePoint(%F, %F), 4326)::geography', $lng, $lat))
            : null;

        DB::table($model->getTable())
            ->where($model->getKeyName(), $model->getKey())
            ->update([$geographyColumn => $point]);
    }

    /**
     * SQL-выражение Haversine + биндинги для не-pgsql драйверов.
     *
     * @param  Builder<covariant Model>  $query
     * @return array{0: string, 1: array<int, float>}
     */
    private function haversineExpression(Builder $query, string $latColumn, string $lngColumn, float $lat, float $lng): array
    {
        if ($query->getConnection()->getDriverName() === 'sqlite') {
            $pdo = $query->getConnection()->getPdo();

            if ($pdo instanceof \PDO && method_exists($pdo, 'sqliteCreateFunction')) {
                $pdo->sqliteCreateFunction(
                    'haversine_km',
                    static fn ($a, $b, $c, $d): ?float => ($a === null || $b === null || $c === null || $d === null)
                        ? null
                        : self::distanceKm((float) $a, (float) $b, (float) $c, (float) $d),
                    4,
                );

                return ["haversine_km({$latColumn}, {$lngColumn}, ?, ?)", [$lat, $lng]];
            }
        }

        // Универсальная SQL-формула (mysql/mariadb и пр.).
        // acos() принимает только [-1, 1]: округление может дать 1.0000000002
        // → greatest(-1.0, least(1.0, ...)) защищает от NaN.
        $expression = sprintf(
            '(%F * acos(greatest(-1.0, least(1.0, cos(radians(?)) * cos(radians(%s)) * cos(radians(%s) - radians(?)) + sin(radians(?)) * sin(radians(%s))))))',
            self::EARTH_RADIUS_KM,
            $latColumn,
            $lngColumn,
            $latColumn,
        );

        return [$expression, [$lat, $lng, $lat]];
    }
}
