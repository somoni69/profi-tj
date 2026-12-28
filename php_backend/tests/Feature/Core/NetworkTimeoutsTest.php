<?php

declare(strict_types=1);

use App\Modules\Auth\Services\TelegramGatewaySender;
use Illuminate\Http\Client\Request;
use Illuminate\Support\Facades\Http;

/*
| Внешний сервис, который не отвечает, не должен держать воркер Octane.
*/

it('limits network time for both storage buckets', function (string $disk): void {
    expect(config("filesystems.disks.{$disk}.http"))->toBe(['connect_timeout' => 3, 'timeout' => 20])
        ->and(config("filesystems.disks.{$disk}.retries"))->toBe(1);
})->with(['public_media', 'private_kyc']);

it('gives up on a silent telegram gateway within four seconds', function (): void {
    config(['profi.otp.telegram_gateway.token' => 'tg-token']);
    $seen = [];

    Http::fake(function (Request $request, array $options) use (&$seen) {
        $seen = $options;

        return Http::response(['ok' => true]);
    });

    expect((new TelegramGatewaySender)->send('+992901234567', '1234')->success)->toBeTrue()
        ->and($seen['connect_timeout'])->toBe(2)
        ->and($seen['timeout'])->toBe(4);
});
