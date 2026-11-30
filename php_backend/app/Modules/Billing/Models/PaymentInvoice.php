<?php

declare(strict_types=1);

namespace App\Modules\Billing\Models;

use App\Enums\InvoiceStatus;
use App\Modules\Auth\Models\User;
use App\Support\Concerns\HasVersion7Uuids;
use Database\Factories\PaymentInvoiceFactory;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

/**
 * Инвойс пополнения через эквайринг (smartpay|alif|dcnext|eskhata).
 * Идемпотентность вебхуков — по provider_invoice_id (unique).
 */
class PaymentInvoice extends Model
{
    /** @use HasFactory<PaymentInvoiceFactory> */
    use HasFactory;

    use HasVersion7Uuids;

    protected $fillable = [
        'user_id',
        'provider',
        'provider_invoice_id',
        'amount_tjs',
        'status',
        'checkout_url',
        'paid_at',
        'idempotency_key',
        'idempotency_fingerprint',
    ];

    protected function casts(): array
    {
        return [
            'amount_tjs' => 'decimal:2',
            'status' => InvoiceStatus::class,
            'paid_at' => 'datetime',
        ];
    }

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class, 'user_id');
    }

    protected static function newFactory(): PaymentInvoiceFactory
    {
        return PaymentInvoiceFactory::new();
    }
}
