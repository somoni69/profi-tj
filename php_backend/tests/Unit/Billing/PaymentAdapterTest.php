<?php

declare(strict_types=1);

use App\Modules\Billing\Models\PaymentInvoice;
use App\Modules\Billing\Services\Payments\AlifAdapter;
use App\Modules\Billing\Services\Payments\DcNextAdapter;
use App\Modules\Billing\Services\Payments\EskhataAdapter;
use App\Modules\Billing\Services\Payments\PaymentProviderInterface;
use App\Modules\Billing\Services\Payments\PaymentProviderRegistry;
use App\Modules\Billing\Services\Payments\SmartpayAdapter;
use Illuminate\Support\Str;

beforeEach(function () {
    foreach (['smartpay', 'alif', 'dcnext', 'eskhata'] as $provider) {
        config([
            "profi.payments.providers.{$provider}.merchant_id" => 'MERCHANT-'.$provider,
            "profi.payments.providers.{$provider}.secret" => 'secret-'.$provider,
        ]);
    }

    $this->invoice = new PaymentInvoice();
    $this->invoice->id = (string) Str::uuid7();
    $this->invoice->amount_tjs = '50.00';
    $this->invoice->provider = 'smartpay';
});

it('builds a signed checkout url for every provider', function (string $provider, string $class, string $path) {
    /** @var PaymentProviderInterface $adapter */
    $adapter = new $class();
    $this->invoice->provider = $provider;

    $url = $adapter->checkoutUrl($this->invoice);
    $base = config("profi.payments.providers.{$provider}.base_url");

    expect($adapter->provider())->toBe($provider)
        ->and($url)->toStartWith($base.'/'.$path.'?');

    parse_str(parse_url($url, PHP_URL_QUERY), $params);

    expect($params['merchant_id'])->toBe('MERCHANT-'.$provider)
        ->and($params['invoice_id'])->toBe($this->invoice->id)
        ->and($params['amount'])->toBe('50.00')
        ->and($params['currency'])->toBe('TJS')
        ->and($params['signature'])->toMatch('/^[0-9a-f]{64}$/');

    // Подпись проверяема: HMAC-SHA256 канонической строки параметров.
    $signature = $params['signature'];
    unset($params['signature']);
    ksort($params);
    $canonical = implode('|', array_map(
        static fn (string $k, string $v): string => $k.'='.$v,
        array_keys($params),
        array_values($params),
    ));

    expect($signature)->toBe(hash_hmac('sha256', $canonical, 'secret-'.$provider));
})->with([
    ['smartpay', SmartpayAdapter::class, 'payment/checkout'],
    ['alif', AlifAdapter::class, 'business/acquiring/checkout'],
    ['dcnext', DcNextAdapter::class, 'ecom/checkout'],
    ['eskhata', EskhataAdapter::class, 'merchant/checkout'],
]);

it('builds deterministic checkout urls', function () {
    $adapter = new SmartpayAdapter();

    expect($adapter->checkoutUrl($this->invoice))
        ->toBe($adapter->checkoutUrl($this->invoice));
});

it('verifies webhook signatures in constant time', function () {
    $adapter = new SmartpayAdapter();
    $body = '{"invoice_id":"abc","amount_tjs":"50.00","status":"paid"}';
    $valid = hash_hmac('sha256', $body, 'secret-smartpay');

    expect($adapter->verifyWebhookSignature($body, $valid))->toBeTrue()
        ->and($adapter->verifyWebhookSignature($body, 'deadbeef'))->toBeFalse()
        ->and($adapter->verifyWebhookSignature($body.' ', $valid))->toBeFalse()
        ->and($adapter->verifyWebhookSignature($body, null))->toBeFalse()
        ->and($adapter->verifyWebhookSignature($body, ''))->toBeFalse();
});

it('rejects webhooks when provider secret is not configured', function () {
    config(['profi.payments.providers.smartpay.secret' => null]);
    $adapter = new SmartpayAdapter();
    $body = '{}';

    expect($adapter->verifyWebhookSignature($body, hash_hmac('sha256', $body, '')))->toBeFalse();
});

it('registry resolves all four adapters and rejects unknown providers', function () {
    $registry = new PaymentProviderRegistry();

    expect($registry->providers())->toBe(['smartpay', 'alif', 'dcnext', 'eskhata'])
        ->and($registry->make('smartpay'))->toBeInstanceOf(SmartpayAdapter::class)
        ->and($registry->make('alif'))->toBeInstanceOf(AlifAdapter::class)
        ->and($registry->make('dcnext'))->toBeInstanceOf(DcNextAdapter::class)
        ->and($registry->make('eskhata'))->toBeInstanceOf(EskhataAdapter::class)
        ->and($registry->has('smartpay'))->toBeTrue()
        ->and($registry->has('paypal'))->toBeFalse();

    $registry->make('paypal');
})->throws(InvalidArgumentException::class, 'Неизвестный платёжный провайдер');