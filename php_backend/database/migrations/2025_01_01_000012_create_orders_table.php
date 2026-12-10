<?php

declare(strict_types=1);

use App\Support\Geo\GeoSchema;
use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('orders', function (Blueprint $table) {
            $table->uuid('id')->primary();
            $table->foreignUuid('client_id')->constrained('users')->cascadeOnDelete();
            $table->foreignUuid('category_id')->constrained();
            $table->foreignUuid('city_id')->constrained();
            $table->foreignUuid('district_id')->nullable()->constrained()->nullOnDelete();
            $table->string('title', 200);
            $table->text('description');
            $table->decimal('budget_tjs', 10, 2)->nullable();
            $table->string('address_text', 255)->nullable();
            $table->decimal('location_latitude', 10, 7)->nullable();
            $table->decimal('location_longitude', 10, 7)->nullable();
            $table->timestamp('desired_date')->nullable();
            $table->string('urgency', 20)->default('flexible');
            $table->string('status', 25)->default('published')->index();
            $table->foreignUuid('chosen_specialist_id')->nullable()->constrained('users')->nullOnDelete();
            $table->smallInteger('bids_count')->default(0);
            $table->timestamps();
        });

        // PostGIS-колонка location только на pgsql (на sqlite — no-op).
        GeoSchema::addPointColumn('orders', 'location');
    }

    public function down(): void
    {
        GeoSchema::dropPointColumn('orders', 'location');
        Schema::dropIfExists('orders');
    }
};
