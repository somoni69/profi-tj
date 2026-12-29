<?php

declare(strict_types=1);

use Illuminate\Console\Scheduling\Schedule;

/*
| Деплой может убить планировщик посреди команды, и блокировка останется.
| Сутки по умолчанию остановили бы автоотмену на день.
*/

it('releases a stuck schedule lock within half an hour', function (string $command): void {
    $event = collect(app(Schedule::class)->events())
        ->first(fn ($event): bool => str_contains((string) $event->command, $command));

    expect($event)->not->toBeNull()
        ->and($event->withoutOverlapping)->toBeTrue()
        ->and($event->expiresAt)->toBe(30);
})->with([
    'orders:cancel-stale',
    'orders:prune-idempotency-records',
    'notifications:prune',
    'billing:prune-webhook-events',
]);
