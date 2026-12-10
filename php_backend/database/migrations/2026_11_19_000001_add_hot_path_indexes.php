<?php

declare(strict_types=1);

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

// Индексы горячих путей: лента заказов, мои заказы/отклики, bbox гео-фильтра,
// крон возврата 48 ч, список чатов. На pgsql FK-колонки индекса не получают
// автоматически (в отличие от MySQL), поэтому client_id/specialist_id индексируем явно.
return new class extends Migration
{
    public function up(): void
    {
        Schema::table('orders', function (Blueprint $table) {
            $table->index(['status', 'category_id', 'city_id'], 'orders_feed_idx');
            $table->index(['client_id', 'created_at'], 'orders_client_created_idx');
            $table->index(['location_latitude', 'location_longitude'], 'orders_location_bbox_idx');
        });

        Schema::table('order_bids', function (Blueprint $table) {
            $table->index(['specialist_id', 'created_at'], 'order_bids_specialist_created_idx');
            $table->index(['status', 'created_at'], 'order_bids_status_created_idx');
        });

        Schema::table('specialist_profiles', function (Blueprint $table) {
            $table->index(['base_latitude', 'base_longitude'], 'specialist_profiles_bbox_idx');
        });

        Schema::table('chats', function (Blueprint $table) {
            $table->index(['client_id', 'last_message_at'], 'chats_client_last_message_idx');
            $table->index(['specialist_id', 'last_message_at'], 'chats_specialist_last_message_idx');
        });
    }

    public function down(): void
    {
        Schema::table('chats', function (Blueprint $table) {
            $table->dropIndex('chats_client_last_message_idx');
            $table->dropIndex('chats_specialist_last_message_idx');
        });

        Schema::table('specialist_profiles', function (Blueprint $table) {
            $table->dropIndex('specialist_profiles_bbox_idx');
        });

        Schema::table('order_bids', function (Blueprint $table) {
            $table->dropIndex('order_bids_specialist_created_idx');
            $table->dropIndex('order_bids_status_created_idx');
        });

        Schema::table('orders', function (Blueprint $table) {
            $table->dropIndex('orders_feed_idx');
            $table->dropIndex('orders_client_created_idx');
            $table->dropIndex('orders_location_bbox_idx');
        });
    }
};
