<?php

declare(strict_types=1);

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

// Реестр отправленных push: защита от дублей при ретрае джобы подбора мастеров.
// Строка — одна доставка; dedupe_key уникален, status = sent означает
// «уведомление уже ушло», повторный захват такого ключа запрещён.
// Старые строки чистит команда push-deliveries:prune (по created_at).
return new class extends Migration
{
    public function up(): void
    {
        Schema::create('push_deliveries', function (Blueprint $table) {
            $table->uuid('id')->primary();
            // Ключ доставки: order:{order_id}:order_published:{user_id} и т.п.
            $table->string('dedupe_key', 190)->unique();
            $table->foreignUuid('user_id')->constrained()->cascadeOnDelete();
            $table->string('type', 64);
            // pending — отправка начата, sent — push доставлен.
            $table->string('status', 16)->default('pending');
            $table->unsignedInteger('attempts')->default(0);
            $table->timestamp('sent_at')->nullable();
            $table->timestamps();

            $table->index(['user_id', 'type']);
            $table->index('created_at');
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('push_deliveries');
    }
};
