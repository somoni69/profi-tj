<?php

declare(strict_types=1);

use App\Modules\Billing\Exceptions\InsufficientBalanceException;
use Illuminate\Http\Request;

it('renders as HTTP 402 with contract error shape', function () {
    $exception = new InsufficientBalanceException('5.00', '2.00');

    $response = $exception->render(new Request());
    $payload = $response->getData(true);

    expect($response->getStatusCode())->toBe(402)
        ->and($payload['message'])->toBe('Недостаточно средств на балансе.')
        ->and($payload['errors']['balance_tjs'][0])->toContain('5.00')
        ->and($payload['errors']['balance_tjs'][0])->toContain('2.00');
});

it('exposes required and available amounts', function () {
    $exception = new InsufficientBalanceException('10.00', '3.50');

    expect($exception->requiredTjs)->toBe('10.00')
        ->and($exception->availableTjs)->toBe('3.50')
        ->and($exception->report())->toBeFalse();
});