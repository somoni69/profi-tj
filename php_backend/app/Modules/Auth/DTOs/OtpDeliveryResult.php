<?php

declare(strict_types=1);

namespace App\Modules\Auth\DTOs;

use Spatie\LaravelData\Data;

/**
 * Результат доставки OTP: канал telegram|sms и флаг успеха.
 */
class OtpDeliveryResult extends Data
{
    public function __construct(
        public string $channel, // 'telegram' | 'sms'
        public bool $success,
    ) {}
}
