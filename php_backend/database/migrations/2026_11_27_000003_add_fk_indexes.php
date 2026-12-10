<?php

declare(strict_types=1);

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

// Индексы по FK-колонкам (аудит H10): на PostgreSQL FK не создаёт индекс
// автоматически (в отличие от MySQL) — публичные и горячие запросы
// (verification/status, отзывы мастера, вложения заказа, матчинг)
// otherwise seq-scan'ят. Составные индексы hot-path миграции не покрывают
// одиночные FK-lookup'и. Повторный запуск безопасен (проверка по имени).
return new class extends Migration
{
    /** @var array<string, list<string>> */
    private array $targets = [
        'passport_verifications' => ['user_id', 'reviewed_by'],
        'order_attachments' => ['order_id'],
        'specialist_portfolio' => ['user_id'],
        'specialist_services' => ['user_id', 'category_id'],
        'reviews' => ['specialist_id', 'client_id'],
        'payment_invoices' => ['user_id'],
        'orders' => ['district_id', 'chosen_specialist_id', 'category_id', 'city_id'],
        'order_bids' => ['wallet_transaction_id'],
        'chats' => ['order_id'],
        'chat_messages' => ['chat_id', 'sender_id'],
    ];

    public function up(): void
    {
        foreach ($this->targets as $table => $columns) {
            $existing = collect(Schema::getIndexes($table))->pluck('name')->all();

            foreach ($columns as $column) {
                $name = "{$table}_{$column}_index";

                if (in_array($name, $existing, true)) {
                    continue;
                }

                Schema::table($table, function (Blueprint $blueprint) use ($column, $name): void {
                    $blueprint->index($column, $name);
                });
            }
        }
    }

    public function down(): void
    {
        foreach ($this->targets as $table => $columns) {
            $existing = collect(Schema::getIndexes($table))->pluck('name')->all();

            foreach ($columns as $column) {
                $name = "{$table}_{$column}_index";

                if (in_array($name, $existing, true)) {
                    Schema::table($table, function (Blueprint $blueprint) use ($name): void {
                        $blueprint->dropIndex($name);
                    });
                }
            }
        }
    }
};
