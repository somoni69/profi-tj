<?php

declare(strict_types=1);

use Illuminate\Database\Migrations\Migration;
use Illuminate\Support\Facades\DB;

// Цен у категорий больше нет: отклик оплачивается пакетом. Старые проверки
// не давали создать подкатегорию без цены. На sqlite их и не было.
return new class extends Migration
{
    public function up(): void
    {
        if (DB::connection()->getDriverName() !== 'pgsql') {
            return;
        }

        DB::statement('ALTER TABLE categories DROP CONSTRAINT IF EXISTS categories_lead_price_range');
        DB::statement('ALTER TABLE categories DROP CONSTRAINT IF EXISTS categories_contact_open_price_positive');
    }

    public function down(): void
    {
        // Категории без цены уже могут быть в базе: вернуть проверки нельзя.
    }
};
