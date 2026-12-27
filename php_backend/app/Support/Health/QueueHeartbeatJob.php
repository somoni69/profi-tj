<?php

declare(strict_types=1);

namespace App\Support\Health;

use Illuminate\Bus\Queueable;
use Illuminate\Contracts\Queue\ShouldBeUnique;
use Illuminate\Contracts\Queue\ShouldQueue;
use Illuminate\Foundation\Bus\Dispatchable;
use Illuminate\Queue\InteractsWithQueue;

/**
 * Отметку воркера ставит сам воркер, пройдя обычную очередь. Уникальность —
 * чтобы за время простоя не накопилась гора одинаковых задач.
 */
class QueueHeartbeatJob implements ShouldBeUnique, ShouldQueue
{
    use Dispatchable;
    use InteractsWithQueue;
    use Queueable;

    public int $tries = 1;

    public int $uniqueFor = 300;

    public function handle(): void
    {
        Heartbeat::beat(Heartbeat::WORKER);
    }
}
