<?php

declare(strict_types=1);

namespace App\Modules\Orders\Models;

use App\Support\Concerns\HasVersion7Uuids;
use Database\Factories\OrderAttachmentFactory;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class OrderAttachment extends Model
{
    /** @use HasFactory<OrderAttachmentFactory> */
    use HasFactory;

    use HasVersion7Uuids;

    protected $fillable = [
        'order_id',
        's3_key',
        'sort_order',
    ];

    protected function casts(): array
    {
        return [
            'sort_order' => 'integer',
        ];
    }

    public function order(): BelongsTo
    {
        return $this->belongsTo(Order::class);
    }

    protected static function newFactory(): OrderAttachmentFactory
    {
        return OrderAttachmentFactory::new();
    }
}
