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

    // Реестр синхронизирован с config (аудит L3): провайдер без конфигурации
    // не считается доступным — TopupRequest и вебхук видят один список.
    public function has(string $provider): bool
    {
        return isset(self::ADAPTERS[$provider])
            && is_array(config('profi.payments.providers.'.$provider));
    }

    /**
     * @return list<string>
     */
    public function providers(): array
    {
        return array_values(array_filter(
            array_keys(self::ADAPTERS),
            fn (string $provider): bool => is_array(config('profi.payments.providers.'.$provider)),
        ));
    }
}
