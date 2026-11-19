<?php

declare(strict_types=1);

namespace App\Enums;

/**
 * Shared kernel enum (wave-1). Значения строго по ROADMAP / docs/api-contract.md.
 */
enum OrderUrgency: string
{
    case Urgent = 'urgent';
    case Today = 'today';
    case Flexible = 'flexible';
}
