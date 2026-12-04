<?php

declare(strict_types=1);

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

// Имя операции, к которой относится запись идемпотентности
// ('orders.bid', 'orders.open-contact'). Скоуп ключа уже обеспечен хранимым
// ключом sha256('<operation>|<key>'), поэтому уникальный индекс не меняется.
//
// Backfill НЕ делаем: legacy-строки должны остаться с operation = NULL,
// иначе fallback-поиск по сырому ключу перестанет их находить и повтор
// старого ключа выполнит мутацию заново.
return new class extends Migration
{
    public function up(): void
    {
        Schema::table('idempotency_records', function (Blueprint $table): void {
            $table->string('operation', 64)->nullable()->after('idempotency_key');
        });
    }

    public function down(): void
    {
        Schema::table('idempotency_records', function (Blueprint $table): void {
            $table->dropColumn('operation');
        });
    }
};
