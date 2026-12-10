<?php

declare(strict_types=1);

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        // Вход только по OTP: без email/password.
        Schema::create('users', function (Blueprint $table) {
            $table->uuid('id')->primary();
            $table->string('phone', 20)->unique(); // +992XXXXXXXXX
            $table->string('name', 120);
            $table->text('avatar_url')->nullable();
            $table->foreignUuid('city_id')->nullable()->constrained()->nullOnDelete();
            $table->string('active_role', 20)->default('client');
            $table->boolean('is_specialist_activated')->default(false);
            $table->string('locale', 5)->default('ru');
            $table->text('fcm_token')->nullable();
            $table->string('status', 20)->default('active');
            $table->timestamps();
            $table->softDeletes();
        });

        Schema::create('sessions', function (Blueprint $table) {
            $table->string('id')->primary();
            $table->foreignUuid('user_id')->nullable()->index();
            $table->string('ip_address', 45)->nullable();
            $table->text('user_agent')->nullable();
            $table->longText('payload');
            $table->integer('last_activity')->index();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('sessions');
        Schema::dropIfExists('users');
    }
};
