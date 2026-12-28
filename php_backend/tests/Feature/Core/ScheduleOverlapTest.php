<?php

declare(strict_types=1);

use Illuminate\Console\Scheduling\Schedule;

/*
| Деплой может убить планировщик посреди команды, и блокировка останется.
| Сутки по умолчанию остановили бы возвраты и автоотмену на день.
*/

it('releases a stuck schedule lock within half an hour', function (string $command): void {
    $event = collect(app(Schedule::class)->events())
        ->first(fn ($event): bool => str_contains((string) $event->command, $command));

    expect($event)->not->toBeNull()
        ->and($event->withoutOverlapping)->toBeTrue()
        ->and($event->expiresAt)->toBe(30);
})->with([
    'billing:refund-expired-bids',
    'billing:reconcile-pending-invoices',
    'billing:retry-webhook-events',
    'billing:prune-webhook-quarantine',
    'billing:prune-webhook-events',
    'billing:audit-wallets',
    'orders:cancel-stale',
    'orders:prune-idempotency-records',
    'notifications:prune',
]);

it('retries unprocessed webhook events every hour', function (): void {
    $event = collect(app(Schedule::class)->events())
        ->first(fn ($event): bool => str_contains((string) $event->command, 'billing:retry-webhook-events'));

    expect($event)->not->toBeNull()
        ->and($event->expression)->toBe('0 * * * *');
});
