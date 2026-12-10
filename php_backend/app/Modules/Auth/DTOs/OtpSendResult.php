<?php

declare(strict_types=1);

namespace App\Modules\Auth\DTOs;

use Spatie\LaravelData\Data;

/**
 * Результат запроса OTP для ответа 202 {data: {channel, expires_in, retry_after}}.
 */
class OtpSendResult extends Data
{
    public function __construct(
        public string $channel, // 'telegram' | 'sms'
        public int $expires_in,
        public int $retry_after,
    ) {}
}
