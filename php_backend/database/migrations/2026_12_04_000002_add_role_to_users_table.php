<?php

declare(strict_types=1);

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

/**
 * Долг M15 — роли в админке: колонка users.role вместо одного флага is_admin.
 *
 * Порядок применения: после 2026_11_18_000001_add_is_admin_to_users_table
 * (is_admin) и до любых правок кода, читающих users.role.
 */
return new class extends Migration
{
    public function up(): void
    {
        Schema::table('users', function (Blueprint $table): void {
            $table->string('role')->default('client')->after('is_admin');
            $table->index('role');
        });

        // Backfill: старый флаг is_admin = true → новая роль admin.
        // Остальные пользователи остаются client (default).
        DB::table('users')->where('is_admin', true)->update(['role' => 'admin']);
    }

    public function down(): void
    {
        Schema::table('users', function (Blueprint $table): void {
            $table->dropIndex(['role']);
            $table->dropColumn('role');
        });
    }
};
