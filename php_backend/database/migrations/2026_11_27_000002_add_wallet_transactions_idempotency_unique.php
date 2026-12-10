<?php

declare(strict_types=1);

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

// Идемпотентность ledger на уровне БД (аудит H1): одно движение средств
// на (user, type, reference, balance_type). balance_type в ключе — потому
// что смешанное списание/возврат пишет ДВЕ строки (bonus + real).
return new class extends Migration
{
    public function up(): void
    {
        Schema::table('wallet_transactions', function (Blueprint $table) {
            $table->unique(
                ['user_id', 'type', 'reference_type', 'reference_id', 'balance_type'],
                'wallet_transactions_idempotency_unique',
            );
        });
    }

    public function down(): void
    {
        Schema::table('wallet_transactions', function (Blueprint $table) {
            $table->dropUnique('wallet_transactions_idempotency_unique');
        });
    }
};
