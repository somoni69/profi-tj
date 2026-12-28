<?php

declare(strict_types=1);

use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

/*
| Wave-1: все миграции ядра проходят на SQLite :memory:,
| все таблицы ROADMAP §4 + дополнения на месте.
*/

it('creates all core tables', function (string $table) {
    expect(Schema::hasTable($table))->toBeTrue("Table {$table} is missing");
})->with([
    'users',
    'sessions',
    'cities',
    'districts',
    'categories',
    'specialist_profiles',
    'passport_verifications',
    'specialist_services',
    'specialist_portfolio',
    'orders',
    'order_attachments',
    'order_bids',
    'client_requests',
    'wallets',
    'wallet_transactions',
    'payment_invoices',
    'purchases',
    'response_accounts',
    'response_entries',
    'chats',
    'chat_messages',
    'reviews',
    'reports',
    'user_notifications',
    'personal_access_tokens',
    'cache',
    'jobs',
]);

it('has no email column on users; password exists only for panel operators', function () {
    expect(Schema::hasColumn('users', 'email'))->toBeFalse()
        ->and(Schema::hasColumn('users', 'login'))->toBeTrue()
        ->and(Schema::hasColumn('users', 'password'))->toBeTrue()
        ->and(Schema::hasColumn('users', 'remember_token'))->toBeTrue()
        ->and(Schema::hasColumn('users', 'phone'))->toBeTrue()
        ->and(Schema::hasColumn('users', 'deleted_at'))->toBeTrue();
});

it('keeps PostGIS geography columns off sqlite', function () {
    // Guard GeoSchema: на sqlite колонки base_location/location отсутствуют,
    // приложение работает через lat/lng decimal. На pgsql проверка обратная
    // (колонки есть) — она отдельным тестом ниже.
    if (config('database.default') !== 'sqlite') {
        $this->markTestSkipped('Проверка для sqlite; на PostgreSQL geography-колонки есть.');
    }

    expect(Schema::hasColumn('specialist_profiles', 'base_location'))->toBeFalse()
        ->and(Schema::hasColumn('orders', 'location'))->toBeFalse()
        ->and(Schema::hasColumn('specialist_profiles', 'base_latitude'))->toBeTrue()
        ->and(Schema::hasColumn('orders', 'location_latitude'))->toBeTrue();
});

it('has PostGIS geography columns on pgsql', function () {
    // Обратная ветка того же guard'а: драйверные различия проверяются
    // в CI-job'е с PostgreSQL + PostGIS.
    if (config('database.default') !== 'pgsql') {
        $this->markTestSkipped('Проверка для PostgreSQL.');
    }

    expect(Schema::hasColumn('specialist_profiles', 'base_location'))->toBeTrue()
        ->and(Schema::hasColumn('orders', 'location'))->toBeTrue()
        ->and(Schema::hasColumn('specialist_profiles', 'base_latitude'))->toBeTrue()
        ->and(Schema::hasColumn('orders', 'location_latitude'))->toBeTrue();
});

it('records all core migrations in the migration log', function () {
    // RefreshDatabase уже прогнал migrate на :memory:; проверяем журнал.
    $ran = DB::table('migrations')->pluck('migration');

    foreach ([
        '2025_01_01_000001_create_cities_table',
        '2025_01_01_000004_create_users_table',
        '2025_01_01_000010_create_wallet_transactions_table',
        '2025_01_01_000012_create_orders_table',
        '2025_01_01_000018_create_reports_table',
    ] as $migration) {
        expect($ran)->toContain($migration);
    }
});

it('adds hot-path indexes for feed, my lists, geo bbox and refund cron', function () {
    $expected = [
        'orders' => ['orders_feed_idx', 'orders_client_created_idx', 'orders_location_bbox_idx', 'orders_status_created_idx'],
        'order_bids' => ['order_bids_specialist_created_idx', 'order_bids_status_created_idx'],
        'specialist_profiles' => ['specialist_profiles_bbox_idx'],
        'users' => ['users_city_id_index'],
        'reviews' => ['reviews_specialist_created_idx'],
        'chats' => ['chats_client_last_message_idx', 'chats_specialist_last_message_idx'],
    ];

    foreach ($expected as $table => $indexes) {
        $existing = Schema::getIndexListing($table);
        foreach ($indexes as $index) {
            expect($existing)->toContain($index);
        }
    }
});
