<?php

declare(strict_types=1);

namespace App\Modules\Billing\Models;

use App\Support\Concerns\HasVersion7Uuids;
use Illuminate\Database\Eloquent\Model;

/**
 * Карантин подозрительных платёжных вебхуков (аудит M2): расхождение суммы,
 * неизвестный статус, replay, повторный платёж. Сырое тело — для ручной сверки.
 */
class WebhookQuarantine extends Model
{
    use HasVersion7Uuids;

    /** Инвойс завис в pending: брошенное пополнение, а не расхождение платежа. */
    public const REASON_PENDING_TIMEOUT = 'pending_timeout';

    protected $table = 'payment_webhook_quarantines';

    protected $fillable = [
        'provider',
        'invoice_id',
        'provider_invoice_id',
        'reason',
        'raw_body',
    ];
}
