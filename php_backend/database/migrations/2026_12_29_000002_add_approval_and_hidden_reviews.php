<?php

declare(strict_types=1);

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

// Мастер виден в приложении и на сайте только после одобрения. Прежние анкеты
// тоже ждут решения. Скрытый отзыв не показывается и не входит в рейтинг.
return new class extends Migration
{
    public function up(): void
    {
        Schema::table('specialist_profiles', function (Blueprint $table): void {
            $table->timestamp('approved_at')->nullable()->index();
            $table->timestamp('declined_at')->nullable();
            $table->string('decline_reason', 500)->nullable();
        });

        Schema::table('reviews', function (Blueprint $table): void {
            $table->timestamp('hidden_at')->nullable();
        });
    }

    public function down(): void
    {
        Schema::table('specialist_profiles', function (Blueprint $table): void {
            $table->dropIndex(['approved_at']);
            $table->dropColumn(['approved_at', 'declined_at', 'decline_reason']);
        });

        Schema::table('reviews', function (Blueprint $table): void {
            $table->dropColumn('hidden_at');
        });
    }
};
