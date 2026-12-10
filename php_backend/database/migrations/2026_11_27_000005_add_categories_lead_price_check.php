<?php

declare(strict_types=1);

use Illuminate\Database\Migrations\Migration;
use Illuminate\Support\Facades\DB;

// Диапазон цены отклика для подкатегорий 3–10 TJS (аудит M17):
// default 0 делал отклики бесплатными. Корневые категории — 0 (не продаются).
return new class extends Migration
{
    public function up(): void
    {
        DB::statement(
            'ALTER TABLE categories ADD CONSTRAINT categories_lead_price_range '
            .'CHECK (parent_id IS NULL OR (lead_price_tjs >= 3 AND lead_price_tjs <= 10))'
        );
    }

    public function down(): void
    {
        DB::statement('ALTER TABLE categories DROP CONSTRAINT categories_lead_price_range');
    }
};
