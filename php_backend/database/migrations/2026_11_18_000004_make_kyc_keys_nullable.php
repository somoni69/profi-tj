<?php

declare(strict_types=1);

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('passport_verifications', function (Blueprint $table) {
            $table->text('passport_front_s3_key')->nullable()->change();
            $table->text('passport_selfie_s3_key')->nullable()->change();
        });
    }

    public function down(): void
    {
        Schema::table('passport_verifications', function (Blueprint $table) {
            $table->text('passport_front_s3_key')->nullable(false)->change();
            $table->text('passport_selfie_s3_key')->nullable(false)->change();
        });
    }
};
