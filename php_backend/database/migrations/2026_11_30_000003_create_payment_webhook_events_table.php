<?php

declare(strict_types=1);

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

// Сырое тело вебхука сохраняется до зачисления. Повтор того же тела
// упирается в unique (provider, body_hash) и не создаёт второе событие.
return new class extends Migration
{
    public function up(): void
    {
        Schema::create('payment_webhook_events', function (Blueprint $table) {
            $table->uuid('id')->primary();
            $table->string('provider', 30);
            $table->char('body_hash', 64);
            $table->uuid('invoice_id')->nullable();
            $table->text('raw_body');
            $table->timestamp('processed_at')->nullable();
            $table->timestamp('created_at')->useCurrent();

            $table->unique(['provider', 'body_hash'], 'payment_webhook_events_provider_body_unique');
            $table->index('invoice_id');
        });

        Schema::table('payment_invoices', function (Blueprint $table) {
            $table->index(['status', 'created_at'], 'payment_invoices_status_created_index');
        });
    }

    public function down(): void
    {
        Schema::table('payment_invoices', function (Blueprint $table) {
            $table->dropIndex('payment_invoices_status_created_index');
        });

        Schema::dropIfExists('payment_webhook_events');
    }
};
