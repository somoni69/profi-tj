<?php

use App\Support\Health\Heartbeat;
use App\Support\Health\QueueHeartbeatJob;
use Illuminate\Foundation\Inspiring;
use Illuminate\Support\Facades\Artisan;
use Illuminate\Support\Facades\Schedule;

Artisan::command('inspire', function () {
    $this->comment(Inspiring::quote());
})->purpose('Display an inspiring quote');

// Реестр доставок push живёт ограниченное время: старые записи не нужны.
Schedule::command('push-deliveries:prune')->daily();

// Отметки для /health: планировщик ставит свою сам, воркер — через очередь.
Schedule::call(function (): void {
    Heartbeat::beat(Heartbeat::SCHEDULER);
    QueueHeartbeatJob::dispatch();
})->name('health:heartbeat')->everyMinute();

// Упавшие задачи держим две недели: успеть разобрать и перезапустить.
Schedule::command('queue:prune-failed --hours=336')->daily();

// Просроченные токены входа больше не действуют, строки только копятся.
Schedule::command('sanctum:prune-expired --hours=24')->daily();
