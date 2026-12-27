<?php

declare(strict_types=1);

namespace App\Modules\Auth\Contracts;

use App\Modules\Auth\DTOs\OtpDeliveryResult;

/**
 * Доставка OTP-кода (реализует wave-2, модуль Auth).
 * Каскад: Telegram Gateway API → fallback OsonSMS.
 * В local/testing код фиксированный (config('profi.otp.fixed_code')).
 */
interface OtpSenderInterface
{
    /** Заданы ли ключи канала: без них отправка заведомо не удастся. */
    public function isConfigured(): bool;

    public function send(string $phone, string $code): OtpDeliveryResult;
}
