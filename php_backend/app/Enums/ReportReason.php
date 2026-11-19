<?php

declare(strict_types=1);

namespace App\Enums;

/**
 * Shared kernel enum (wave-1). Значения строго по ROADMAP / docs/api-contract.md.
 */
enum ReportReason: string
{
    case Spam = 'spam';
    case Fraud = 'fraud';
    case Abuse = 'abuse';
    case Other = 'other';
}
