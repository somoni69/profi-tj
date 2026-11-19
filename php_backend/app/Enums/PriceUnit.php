<?php

declare(strict_types=1);

namespace App\Enums;

/**
 * Shared kernel enum (wave-1). Значения строго по ROADMAP / docs/api-contract.md.
 */
enum PriceUnit: string
{
    case Project = 'project';
    case Hour = 'hour';
    case M2 = 'm2';
    case Item = 'item';
}
