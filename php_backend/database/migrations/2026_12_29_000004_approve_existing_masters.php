<?php

declare(strict_types=1);

use Illuminate\Database\Migrations\Migration;
use Illuminate\Support\Facades\DB;

// Решение владельца от 29.12.2026: мастера, которые уже работали до появления
// проверки, одобрены разом. Отклонённых и заблокированных не трогаем, новые
// анкеты по-прежнему ждут решения в панели.
return new class extends Migration
{
    public function up(): void
    {
        DB::table('specialist_profiles')
            ->whereNull('approved_at')
            ->whereNull('declined_at')
            ->whereIn('user_id', DB::table('users')
                ->select('id')
                ->where('is_specialist_activated', true)
                ->where('status', 'active')
                ->whereNull('deleted_at'))
            ->update(['approved_at' => now()]);
    }

    public function down(): void
    {
        // Кого одобрила миграция, а кого админ, уже не различить.
    }
};
