<?php

declare(strict_types=1);

namespace App\Enums;

/**
 * Shared kernel enum (wave-1). Значения строго по ROADMAP / docs/api-contract.md.
 */
enum WalletTransactionType: string
{
    case Topup = 'topup';
    case WelcomeBonus = 'welcome_bonus';
    case BidCharge = 'bid_charge';
    case BidRefund = 'bid_refund';
    case VipBoost = 'vip_boost';
    case Subscription = 'subscription';
    case AccountClosure = 'account_closure';
}
