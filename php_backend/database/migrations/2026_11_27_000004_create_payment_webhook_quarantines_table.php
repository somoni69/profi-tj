<?php

declare(strict_types=1);

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

// Карантин платёжных вебхуков (аудит M2): 4xx провайдеры не ретраят,
// расхождения нельзя терять — сохраняем сырое тело для ручной сверки.
return new class extends Migration
{
    public function up(): void
    {
        Schema::create('payment_webhook_quarantines', function (Blueprint $table) {
            $table->uuid('id')->primary();
            $table->string('provider', 30);
            $table->uuid('invoice_id')->nullable();
            $table->string('provider_invoice_id', 120)->nullable();
            $table->string('reason', 255);
            $table->text('raw_body');
            $table->timestamps();

            $table->index(['provider', 'created_at']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('payment_webhook_quarantines');
    }
};
