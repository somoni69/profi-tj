<?php

declare(strict_types=1);

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

// Новая модель оплаты: заявки, которые подтверждает оператор, и счётчик
// откликов мастера. Старые таблицы кошелька остаются в базе как архив.
return new class extends Migration
{
    public function up(): void
    {
        Schema::create('purchases', function (Blueprint $table): void {
            $table->uuid('id')->primary();
            $table->foreignUuid('user_id')->constrained()->cascadeOnDelete();
            $table->string('kind', 20);
            $table->string('plan_code', 30)->nullable();
            $table->foreignUuid('specialist_id')->nullable()->constrained('users')->nullOnDelete();
            $table->decimal('amount_tjs', 10, 2)->nullable();
            $table->unsignedInteger('responses')->nullable();
            $table->unsignedInteger('period_days')->nullable();
            $table->string('comment', 500)->nullable();
            $table->string('status', 20)->default('pending');
            $table->string('reject_reason', 500)->nullable();
            $table->foreignUuid('decided_by')->nullable()->constrained('users')->nullOnDelete();
            $table->timestamp('decided_at')->nullable();
            $table->timestamps();

            $table->index(['status', 'created_at']);
            $table->index(['user_id', 'created_at']);
        });

        Schema::create('response_accounts', function (Blueprint $table): void {
            $table->uuid('user_id')->primary();
            $table->foreign('user_id')->references('id')->on('users')->cascadeOnDelete();
            $table->unsignedInteger('responses_left')->default(0);
            $table->timestamp('company_until')->nullable();
            $table->timestamps();
        });

        // Неизменяемая история: каждое начисление и каждый отклик — своя строка.
        Schema::create('response_entries', function (Blueprint $table): void {
            $table->uuid('id')->primary();
            $table->foreignUuid('user_id')->constrained()->cascadeOnDelete();
            $table->integer('delta');
            $table->unsignedInteger('balance_after');
            $table->foreignUuid('purchase_id')->nullable()->unique()->constrained()->nullOnDelete();
            $table->foreignUuid('order_id')->nullable()->constrained()->nullOnDelete();
            $table->timestamp('created_at')->nullable();

            $table->unique(['user_id', 'order_id']);
        });

        // Чат из анкеты мастера не привязан к заказу.
        Schema::table('chats', function (Blueprint $table): void {
            $table->uuid('order_id')->nullable()->change();
        });
        DB::statement('CREATE UNIQUE INDEX chats_direct_unique ON chats (client_id, specialist_id) WHERE order_id IS NULL');

        Schema::table('order_bids', function (Blueprint $table): void {
            $table->decimal('paid_amount_tjs', 8, 2)->default(0)->change();
        });
    }

    public function down(): void
    {
        DB::statement('DROP INDEX IF EXISTS chats_direct_unique');
        Schema::dropIfExists('response_entries');
        Schema::dropIfExists('response_accounts');
        Schema::dropIfExists('purchases');
    }
};
