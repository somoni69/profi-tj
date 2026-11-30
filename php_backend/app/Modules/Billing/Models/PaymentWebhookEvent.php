<?php

declare(strict_types=1);

namespace App\Modules\Billing\Models;

use App\Support\Concerns\HasVersion7Uuids;
use Illuminate\Database\Eloquent\Model;

/**
 * Принятый вебхук оплаты. Зачисление делает ProcessPaymentWebhookJob.
 * Повтор того же raw body находит эту строку и не создаёт второе событие.
 */
class PaymentWebhookEvent extends Model
{
    use HasVersion7Uuids;

    public $timestamps = false;

    protected $fillable = [
        'provider',
        'body_hash',
        'invoice_id',
        'raw_body',
        'processed_at',
        'created_at',
    ];

    protected function casts(): array
    {
        return [
            'processed_at' => 'datetime',
            'created_at' => 'datetime',
        ];
    }
}
