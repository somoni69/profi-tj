<?php

declare(strict_types=1);

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

// «Проверено» — за Instagram или Telegram мастера. Сами имена видит только админка.
return new class extends Migration
{
    public function up(): void
    {
        Schema::table('specialist_profiles', function (Blueprint $table): void {
            $table->string('instagram_username', 30)->nullable();
            $table->string('telegram_username', 32)->nullable();
            $table->timestamp('socials_added_at')->nullable();
            $table->timestamp('badge_revoked_at')->nullable();
            $table->string('badge_revoked_reason', 500)->nullable();
        });
    }

    public function down(): void
    {
        Schema::table('specialist_profiles', function (Blueprint $table): void {
            $table->dropColumn([
                'instagram_username',
                'telegram_username',
                'socials_added_at',
                'badge_revoked_at',
                'badge_revoked_reason',
            ]);
        });
    }
};
