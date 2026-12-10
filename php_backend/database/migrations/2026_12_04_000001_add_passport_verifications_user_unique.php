<?php

declare(strict_types=1);

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

// Одна заявка на мастера: сервис обновляет запись при повторной подаче
// после rejected. Unique закрывает гонку двух параллельных POST, которая
// создавала две pending-заявки (вторая зависала навсегда).
return new class extends Migration
{
    public function up(): void
    {
        Schema::table('passport_verifications', function (Blueprint $table) {
            $table->unique('user_id', 'passport_verifications_user_unique');
        });
    }

    public function down(): void
    {
        Schema::table('passport_verifications', function (Blueprint $table) {
            $table->dropUnique('passport_verifications_user_unique');
        });
    }
};
