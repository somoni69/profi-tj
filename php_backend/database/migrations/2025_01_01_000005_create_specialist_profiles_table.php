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
        Schema::create('specialist_profiles', function (Blueprint $table) {
            $table->uuid('user_id')->primary();
            $table->foreign('user_id')->references('id')->on('users')->cascadeOnDelete();
            $table->text('bio')->nullable();
            $table->smallInteger('experience_years')->default(0);
            $table->boolean('is_verified_passport')->default(false);
            $table->decimal('rating_avg', 3, 2)->default(0)->index();
            $table->integer('reviews_count')->default(0);
            $table->integer('completed_orders_count')->default(0);
            $table->decimal('base_latitude', 10, 7)->nullable();
            $table->decimal('base_longitude', 10, 7)->nullable();
            $table->smallInteger('service_radius_km')->default(15);
            $table->boolean('is_available')->default(true);
            $table->timestamps();
        });

        // PostGIS-колонка base_location только на pgsql (на sqlite — no-op).
        GeoSchema::addPointColumn('specialist_profiles', 'base_location');
    }

    public function down(): void
    {
        GeoSchema::dropPointColumn('specialist_profiles', 'base_location');
        Schema::dropIfExists('specialist_profiles');
    }
};
