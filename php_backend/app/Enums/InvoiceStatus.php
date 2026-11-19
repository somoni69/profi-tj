<?php

declare(strict_types=1);

namespace App\Enums;

/**
 * Shared kernel enum (wave-1). Значения строго по ROADMAP / docs/api-contract.md.
 */
enum InvoiceStatus: string
{
    case Pending = 'pending';
    case Paid = 'paid';
    case Failed = 'failed';
    case Cancelled = 'cancelled';
}
