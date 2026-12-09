<?php

declare(strict_types=1);

use Illuminate\Database\Migrations\Migration;
use Illuminate\Support\Facades\DB;

// Цена открытия контакта для подкатегорий должна быть > 0 (аудит H1).
// Нулевая цена уводила POST /orders/{id}/open-contact в WalletService::debit()
// с суммой 0 → RuntimeException → постоянный HTTP 500.
// Корневые категории не продаются — для них 0 допустим (как у lead_price_tjs).
return new class extends Migration
{
    public function up(): void
    {
        DB::statement(
            'ALTER TABLE categories ADD CONSTRAINT categories_contact_open_price_positive '
            .'CHECK (parent_id IS NULL OR contact_open_price_tjs > 0)'
        );
    }

    public function down(): void
    {
        DB::statement('ALTER TABLE categories DROP CONSTRAINT categories_contact_open_price_positive');
    }
};
