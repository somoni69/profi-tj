<?php

declare(strict_types=1);

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

// Журнал действий администраторов: блок/разблок пользователя, вкл/выкл
// категории, отмена заказа, решение по KYC и жалобе, отметка лида.
// Append-only: строки не обновляются и не удаляются (только откат транзакции).
// actor_id ссылается на users с nullOnDelete — журнал переживает удаление
// аккаунта админа, а actor_name хранит снимок имени на момент действия.
return new class extends Migration
{
    public function up(): void
    {
        Schema::create('admin_actions', function (Blueprint $table): void {
            $table->uuid('id')->primary();
            $table->foreignUuid('actor_id')->nullable()->constrained('users')->nullOnDelete();
            $table->string('actor_name', 120)->nullable();
            $table->string('action', 64);
            $table->string('target_type', 32);
            $table->string('target_id', 64)->nullable();
            $table->json('meta')->nullable();
            $table->timestamp('created_at')->useCurrent();

            $table->index('action');
            $table->index(['target_type', 'target_id']);
            $table->index('created_at');
            // actor_id — внешний ключ: на pgsql FK-колонки не индексируются
            // автоматически. Индекс нужен и фильтру «действия этого админа»,
            // и каскаду nullOnDelete при удалении аккаунта.
            $table->index('actor_id');
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('admin_actions');
    }
};
