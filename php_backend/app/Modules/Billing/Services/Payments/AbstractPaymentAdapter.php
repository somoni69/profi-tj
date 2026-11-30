<?php

declare(strict_types=1);

namespace App\Modules\Billing\Services\Payments;

use App\Modules\Billing\Models\PaymentInvoice;
use RuntimeException;

/**
 * Базовый адаптер эквайринга: checkout_url строится из config/profi.php
 * (base_url + путь провайдера) с параметрами merchant_id, invoice_id,
 * amount, currency и HMAC-SHA256 подписью.
 *
 * ВНИМАНИЕ (интегратору): путь checkout и каноническая строка подписи —
 * рабочий шаблон до получения боевой документации банка. При интеграции
 * уточняются: реальный эндпоинт, набор параметров, алгоритм подписи.
 * Секреты — только из env (config('profi.payments.providers.*.secret')).
 */
abstract class AbstractPaymentAdapter implements PaymentProviderInterface
{
    /**
     * Путь платёжной страницы относительно base_url провайдера.
     */
    abstract protected function checkoutPath(): string;

    public function checkoutUrl(PaymentInvoice $invoice): string
    {
        $config = $this->config();

        $params = [
            'merchant_id' => (string) ($config['merchant_id'] ?? ''),
            'invoice_id' => (string) $invoice->id,
            'amount' => (string) $invoice->amount_tjs,
            'currency' => 'TJS',
        ];

        $params['signature'] = $this->signCheckout($params);

        return rtrim((string) ($config['base_url'] ?? ''), '/')
            .'/'.$this->checkoutPath()
            .'?'.http_build_query($params, '', '&', PHP_QUERY_RFC3986);
    }

    public function verifyWebhookSignature(string $rawBody, ?string $signature): bool
    {
        $secret = $this->secret();

        if ($secret === '' || $signature === null || $signature === '') {
            return false;
        }

        $expected = hash_hmac('sha256', $rawBody, $secret);

        // hash_equals в PHP 8 предупреждает при разной длине строк.
        if (strlen($signature) !== strlen($expected)) {
            return false;
        }

        return hash_equals($expected, $signature);
    }

    /**
     * Каноническая строка для подписи checkout-параметров (без signature).
     */
    protected function signCheckout(array $params): string
    {
        ksort($params);

        $canonical = implode('|', array_map(
            static fn (string $key, string $value): string => $key.'='.$value,
            array_keys($params),
            array_values($params),
        ));

        return hash_hmac('sha256', $canonical, $this->secret());
    }

    protected function secret(): string
    {
        return (string) ($this->config()['secret'] ?? '');
    }

    /**
     * @return array<string, mixed>
     */
    protected function config(): array
    {
        $config = config('profi.payments.providers.'.$this->provider());

        if (! is_array($config)) {
            throw new RuntimeException("Не настроен платёжный провайдер {$this->provider()}.");
        }

        return $config;
    }
}
