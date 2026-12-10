<?php

declare(strict_types=1);

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('order_bids', function (Blueprint $table) {
            $table->uuid('id')->primary();
            $table->foreignUuid('order_id')->constrained()->cascadeOnDelete();
            $table->foreignUuid('specialist_id')->constrained('users')->cascadeOnDelete();
            $table->decimal('proposed_price_tjs', 10, 2)->nullable();
            $table->text('message');
            $table->decimal('paid_amount_tjs', 8, 2);
            $table->foreignUuid('wallet_transaction_id')->nullable()->constrained('wallet_transactions')->nullOnDelete();
            $table->string('status', 25)->default('sent');
            $table->timestamps();

            $table->unique(['order_id', 'specialist_id']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('order_bids');
    }
};
