<?php

declare(strict_types=1);

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        // Неизменяемый финансовый ledger: только created_at, без updated_at.
        Schema::create('wallet_transactions', function (Blueprint $table) {
            $table->uuid('id')->primary();
            $table->foreignUuid('user_id')->constrained();
            $table->string('type', 30); // topup|bid_charge|bid_refund|vip_boost|subscription|account_closure
            $table->decimal('amount_tjs', 10, 2); // + начисление, - списание
            $table->string('balance_type', 15); // real|bonus
            $table->decimal('balance_after_tjs', 10, 2);
            $table->string('reference_type', 50)->nullable();
            $table->uuid('reference_id')->nullable();
            $table->string('description', 255);
            $table->timestamp('created_at')->nullable();

            $table->index(['user_id', 'created_at']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('wallet_transactions');
    }
};
