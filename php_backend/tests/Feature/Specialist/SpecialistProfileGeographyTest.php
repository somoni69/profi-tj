<?php

declare(strict_types=1);

use App\Modules\Specialist\Models\SpecialistProfile;
use App\Support\Geo\GeoMatching;
use App\Support\Geo\GeoSchema;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Support\Facades\DB;

/*
| Инвариант «lat/lng ⇒ geography»: после сохранения анкеты мастера
| GEOGRAPHY-колонка синхронизируется с парой base_latitude/base_longitude.
| На драйверах без PostGIS всё — no-op.
*/

it('syncs the geography point when the profile is created with coordinates', function () {
    $spy = new class
    {
        /** @var list<array<string, mixed>> */
        public array $calls = [];

        public function syncGeographyPoint(Model $model, string $column, ?float $lat, ?float $lng): void
        {
            $this->calls[] = [
                'user_id' => $model->getKey(),
                'column' => $column,
                'lat' => $lat,
                'lng' => $lng,
            ];
        }
    };

    $this->app->instance(GeoMatching::class, $spy);

    $profile = SpecialistProfile::factory()->create([
        'base_latitude' => 38.5598,
        'base_longitude' => 68.7870,
    ]);

    expect($spy->calls)->toHaveCount(1)
        ->and($spy->calls[0]['column'])->toBe('base_location')
        ->and($spy->calls[0]['lat'])->toBe(38.5598)
        ->and($spy->calls[0]['lng'])->toBe(68.787)
        ->and($spy->calls[0]['user_id'])->toBe($profile->user_id);
});

it('syncs the geography point again when the coordinates change', function () {
    $profile = SpecialistProfile::factory()->create([
        'base_latitude' => 38.5598,
        'base_longitude' => 68.7870,
    ]);

    $spy = new class
    {
        /** @var list<array<string, mixed>> */
        public array $calls = [];

        public function syncGeographyPoint(Model $model, string $column, ?float $lat, ?float $lng): void
        {
            $this->calls[] = ['lat' => $lat, 'lng' => $lng];
        }
    };

    $this->app->instance(GeoMatching::class, $spy);

    $profile->update([
        'base_latitude' => 39.0000,
        'base_longitude' => 69.0000,
    ]);

    expect($spy->calls)->toHaveCount(1)
        ->and($spy->calls[0]['lat'])->toBe(39.0)
        ->and($spy->calls[0]['lng'])->toBe(69.0);
});

it('keeps the geography point untouched when the coordinates do not change', function () {
    $profile = SpecialistProfile::factory()->create([
        'base_latitude' => 38.5598,
        'base_longitude' => 68.7870,
    ]);

    $spy = new class
    {
        /** @var list<array<string, mixed>> */
        public array $calls = [];

        public function syncGeographyPoint(Model $model, string $column, ?float $lat, ?float $lng): void
        {
            $this->calls[] = ['lat' => $lat, 'lng' => $lng];
        }
    };

    $this->app->instance(GeoMatching::class, $spy);

    $profile->update(['bio' => 'Новое описание анкеты']);

    expect($spy->calls)->toBe([]);
});

it('writes no geography column on a driver without PostGIS', function () {
    if (GeoSchema::isPostgres()) {
        $this->markTestSkipped('На PostgreSQL PostGIS есть — geography-колонка пишется (проверяет следующий тест).');
    }

    $queries = [];

    DB::listen(function ($query) use (&$queries): void {
        $queries[] = $query->sql;
    });

    $profile = SpecialistProfile::factory()->create([
        'base_latitude' => 38.5598,
        'base_longitude' => 68.7870,
    ]);

    expect($profile->base_latitude)->toBe('38.5598000')
        ->and($profile->base_longitude)->toBe('68.7870000');

    $geographyQueries = array_values(array_filter(
        $queries,
        fn (string $sql): bool => str_contains($sql, 'base_location'),
    ));

    expect($geographyQueries)->toBe([]);
});

it('writes the geography point on a driver with PostGIS', function () {
    if (! GeoSchema::isPostgres()) {
        $this->markTestSkipped('PostGIS доступен только на PostgreSQL.');
    }

    $profile = SpecialistProfile::factory()->create([
        'base_latitude' => 38.5598,
        'base_longitude' => 68.7870,
    ]);

    // Точка лежит в отдельной колонке, читаем её сырым запросом: модель
    // про geography ничего не знает (cast'а нет).
    $point = DB::table('specialist_profiles')
        ->where('user_id', $profile->user_id)
        ->value('base_location');

    expect($point)->toBeString()
        ->and((string) $point)->not->toBe('');
});
