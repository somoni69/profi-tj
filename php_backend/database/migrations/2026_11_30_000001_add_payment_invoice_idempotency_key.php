<?php

declare(strict_types=1);

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

// Повтор POST /wallet/topup с тем же Idempotency-Key не создаёт второй инвойс.
// NULL-ключ не уникален: несколько пополнений без заголовка по-прежнему разрешены.
return new class extends Migration
{
    public function up(): void
    {
        Schema::table('payment_invoices', function (Blueprint $table) {
            $table->string('idempotency_key', 80)->nullable();
            $table->string('idempotency_fingerprint', 64)->nullable();

            $table->unique(
                ['user_id', 'idempotency_key'],
                'payment_invoices_user_idempotency_unique',
            );
        });
    }

    public function down(): void
    {
        Schema::table('payment_invoices', function (Blueprint $table) {
            $table->dropUnique('payment_invoices_user_idempotency_unique');
            $table->dropColumn(['idempotency_key', 'idempotency_fingerprint']);
        });
    }
};
