<?php

declare(strict_types=1);

namespace App\Enums;

/**
 * Shared kernel enum (wave-1). Значения строго по ROADMAP / docs/api-contract.md.
 */
enum BidStatus: string
{
    case Sent = 'sent';
    case ViewedByClient = 'viewed_by_client';
    case ContactsExchanged = 'contacts_exchanged';
    case Accepted = 'accepted';
    case Rejected = 'rejected';
    case Refunded = 'refunded';
}
