<?php

declare(strict_types=1);

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('districts', function (Blueprint $table) {
            $table->uuid('id')->primary();
            $table->foreignUuid('city_id')->constrained()->cascadeOnDelete();
            $table->string('name_ru', 120);
            $table->string('name_tg', 120);
            $table->timestamps();

            $table->unique(['city_id', 'name_ru']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('districts');
    }
};
