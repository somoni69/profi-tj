<?php

declare(strict_types=1);

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

// Индексы под списки: лента заказов (status + свежие сверху), подбор и каталог
// мастеров по городу (FK users.city_id на PostgreSQL сам не индексируется),
// отзывы мастера в порядке даты.
return new class extends Migration
{
    /** @var array<string, array{0: string, 1: list<string>}> */
    private array $indexes = [
        'users_city_id_index' => ['users', ['city_id']],
        'orders_status_created_idx' => ['orders', ['status', 'created_at']],
        'reviews_specialist_created_idx' => ['reviews', ['specialist_id', 'created_at']],
    ];

    public function up(): void
    {
        foreach ($this->indexes as $name => [$table, $columns]) {
            if (in_array($name, Schema::getIndexListing($table), true)) {
                continue;
            }

            Schema::table($table, function (Blueprint $blueprint) use ($columns, $name): void {
                $blueprint->index($columns, $name);
            });
        }
    }

    public function down(): void
    {
        foreach ($this->indexes as $name => [$table]) {
            if (! in_array($name, Schema::getIndexListing($table), true)) {
                continue;
            }

            Schema::table($table, function (Blueprint $blueprint) use ($name): void {
                $blueprint->dropIndex($name);
            });
        }
    }
};
