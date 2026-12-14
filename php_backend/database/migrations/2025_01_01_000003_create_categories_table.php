<?php

declare(strict_types=1);

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('categories', function (Blueprint $table) {
            $table->uuid('id');
            // Табличный primary ДО строки FK: fluent ->primary() на колонке
            // превращается в команду только в addImpliedCommands() при toSql —
            // уже ПОСЛЕ foreign-команды. На PostgreSQL FK-ALTER тогда падает
            // (PK ещё нет) — весь сьют в CI красным с первого теста.
            $table->primary('id');
            $table->foreignUuid('parent_id')->nullable()->constrained('categories')->nullOnDelete();
            $table->string('slug', 120)->unique();
            $table->string('name_ru', 150);
            $table->string('name_tg', 150);
            $table->text('icon_svg')->nullable();
            $table->decimal('lead_price_tjs', 8, 2)->default(0);
            $table->decimal('contact_open_price_tjs', 8, 2)->default(0);
            $table->integer('sort_order')->default(0);
            $table->boolean('is_active')->default(true);
            $table->timestamps();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('categories');
    }
};
