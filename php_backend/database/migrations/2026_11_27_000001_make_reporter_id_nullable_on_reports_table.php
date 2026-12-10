<?php

declare(strict_types=1);

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

// Гостевые жалобы (AGENTS.md п.8, требования ревью App Store / Google Play):
// reporter_id становится nullable, жалобу можно подать без авторизации.
return new class extends Migration
{
    public function up(): void
    {
        Schema::table('reports', function (Blueprint $table) {
            $table->dropForeign(['reporter_id']);
        });

        Schema::table('reports', function (Blueprint $table) {
            $table->uuid('reporter_id')->nullable()->change();
            $table->foreign('reporter_id')->references('id')->on('users')->cascadeOnDelete();
        });
    }

    public function down(): void
    {
        DB::table('reports')->whereNull('reporter_id')->delete();

        Schema::table('reports', function (Blueprint $table) {
            $table->dropForeign(['reporter_id']);
        });

        Schema::table('reports', function (Blueprint $table) {
            $table->uuid('reporter_id')->nullable(false)->change();
            $table->foreign('reporter_id')->references('id')->on('users')->cascadeOnDelete();
        });
    }
};
