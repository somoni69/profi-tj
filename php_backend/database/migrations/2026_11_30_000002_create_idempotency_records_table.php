<?php

declare(strict_types=1);

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

// Повтор денежного POST с тем же Idempotency-Key возвращает сохранённый ответ.
// Ключ уникален в паре с пользователем; NULL не используется — без заголовка строка не пишется.
return new class extends Migration
{
    public function up(): void
    {
        Schema::create('idempotency_records', function (Blueprint $table) {
            $table->uuid('id')->primary();
            $table->foreignUuid('user_id')->constrained()->cascadeOnDelete();
            $table->string('idempotency_key', 80);
            $table->char('fingerprint', 64);
            $table->unsignedSmallInteger('http_status');
            $table->json('response_body');
            $table->timestamp('created_at')->useCurrent();

            $table->unique(['user_id', 'idempotency_key'], 'idempotency_records_user_key_unique');
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('idempotency_records');
    }
};
