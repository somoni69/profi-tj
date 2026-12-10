<?php

declare(strict_types=1);

namespace App\Modules\Billing\Services\Payments;

use App\Modules\Billing\Models\PaymentInvoice;

/**
 * Единый контракт адаптера платёжного провайдера (эквайринг ТЖ).
 *
 * Реальных боевых API на этапе разработки нет: адаптер строит checkout_url
 * по шаблону из config/profi.php (payments.providers.{name}.base_url +
 * merchant_id + secret) и подписывает параметры HMAC-SHA256.
 * Боевые эндпоинты и формат подписи уточняются при интеграции с банком.
 */
interface PaymentProviderInterface
{
    /**
     * Машинное имя провайдера: smartpay|alif|dcnext|eskhata.
     */
    public function provider(): string;

    /**
     * URL платёжной страницы для открытия во WebView/внешнем браузере.
     */
    public function checkoutUrl(PaymentInvoice $invoice): string;

    /**
     * Constant-time проверка HMAC-подписи вебхука (X-Signature):
     * hash_hmac('sha256', rawBody, secret провайдера).
     */
    public function verifyWebhookSignature(string $rawBody, ?string $signature): bool;
}
