<?php

declare(strict_types=1);

namespace App\Modules\Billing\Services\Payments;

use InvalidArgumentException;

/**
 * Реестр адаптеров платёжных провайдеров. Список допустимых провайдеров
 * синхронизирован с config/profi.php payments.providers.
 */
class PaymentProviderRegistry
{
    /** @var array<string, class-string<PaymentProviderInterface>> */
    private const ADAPTERS = [
        'smartpay' => SmartpayAdapter::class,
        'alif' => AlifAdapter::class,
        'dcnext' => DcNextAdapter::class,
        'eskhata' => EskhataAdapter::class,
    ];

    public function make(string $provider): PaymentProviderInterface
    {
        if (! isset(self::ADAPTERS[$provider])) {
            throw new InvalidArgumentException("Неизвестный платёжный провайдер: {$provider}.");
        }

        return app(self::ADAPTERS[$provider]);
    }

    public function has(string $provider): bool
    {
        return isset(self::ADAPTERS[$provider]);
    }

    /**
     * @return list<string>
     */
    public function providers(): array
    {
        return array_keys(self::ADAPTERS);
    }
}