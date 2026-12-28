<?php

declare(strict_types=1);

use App\Modules\Auth\Jobs\SendOtpJob;
use App\Modules\Auth\Models\User;
use App\Modules\Billing\Jobs\ProcessPaymentWebhookJob;
use App\Modules\Catalog\Models\Category;
use App\Modules\Catalog\Models\City;
use App\Modules\Orders\Jobs\MatchSpecialistsJob;
use App\Modules\Orders\Jobs\SendPushJob;
use App\Modules\Orders\Models\Order;
use App\Modules\Reviews\Jobs\RecalculateSpecialistRating;
use App\Modules\Specialist\Models\SpecialistService;
use App\Support\Push\DeliverPushJob;
use App\Support\Queue\QueueName;
use Illuminate\Support\Facades\DB;
use Tests\Feature\Specialist\Support\CreatesMasters;

/*
| Приоритеты очередей: high → default → low.
| Задачи ставятся в настоящую очередь (драйвер database на SQLite), чтобы
| проверить и имя очереди, и сериализацию задачи.
*/

beforeEach(function (): void {
    config(['queue.default' => 'database']);
});

/**
 * Очередь единственной поставленной задачи и сама задача после unserialize.
 *
 * @return array{0: string, 1: object}
 */
function queuePriorityStoredJob(): array
{
    $row = DB::table('jobs')->sole();
    $payload = json_decode($row->payload, true, flags: JSON_THROW_ON_ERROR);
    $command = $payload['data']['command'];

    // Зашифрованная задача (ShouldBeEncrypted) — не сериализованный объект «O:…».
    return [$row->queue, unserialize(str_starts_with($command, 'O:') ? $command : decrypt($command))];
}

it('puts login codes on the high queue', function (): void {
    SendOtpJob::dispatch('+992901234567', '4321');

    [$queue, $job] = queuePriorityStoredJob();

    // Номер и код не лежат в очереди открытым текстом.
    expect(DB::table('jobs')->value('payload'))->not->toContain('992901234567');

    expect($queue)->toBe('high')
        ->and($job)->toBeInstanceOf(SendOtpJob::class)
        ->and($job->phone)->toBe('+992901234567')
        ->and($job->code)->toBe('4321');
});

it('puts payment crediting on the high queue', function (): void {
    ProcessPaymentWebhookJob::dispatch('event-1');

    [$queue, $job] = queuePriorityStoredJob();

    expect($queue)->toBe('high')
        ->and($job)->toBeInstanceOf(ProcessPaymentWebhookJob::class)
        ->and($job->eventId)->toBe('event-1');
});

it('puts personal order pushes on the default queue', function (): void {
    config(['queue.connections.database.queue' => 'default']);
    $user = User::factory()->create();

    SendPushJob::dispatch($user, 'Заголовок', 'Текст', ['type' => 'test'], dedupeKey: 'key-1');

    [$queue, $job] = queuePriorityStoredJob();

    expect($queue)->toBe('default')
        ->and($job)->toBeInstanceOf(SendPushJob::class)
        ->and($job->user->id)->toBe($user->id)
        ->and($job->data)->toBe(['type' => 'test'])
        ->and($job->dedupeKey)->toBe('key-1');
});

it('puts shared pushes on the default queue', function (): void {
    config(['queue.connections.database.queue' => 'default']);
    $user = User::factory()->create();

    DeliverPushJob::dispatch($user, 'Заголовок', 'Текст', ['type' => 'test']);

    [$queue, $job] = queuePriorityStoredJob();

    expect($queue)->toBe('default')
        ->and($job)->toBeInstanceOf(DeliverPushJob::class)
        ->and($job->user->id)->toBe($user->id)
        ->and($job->data)->toBe(['type' => 'test']);
});

it('puts mass new order pushes on the low queue', function (): void {
    $city = City::factory()->create();
    $category = Category::factory()->create();
    $order = Order::factory()->create(['city_id' => $city->id, 'category_id' => $category->id]);
    $master = CreatesMasters::make([], ['city_id' => $city->id]);
    SpecialistService::factory()->create(['user_id' => $master->user_id, 'category_id' => $category->id]);

    (new MatchSpecialistsJob($order))->handle();

    [$queue, $job] = queuePriorityStoredJob();

    expect($queue)->toBe('low')
        ->and($job)->toBeInstanceOf(SendPushJob::class)
        ->and($job->user->id)->toBe($master->user_id)
        ->and($job->data['type'])->toBe('order_published');
});

it('keeps matching on the default queue of the connection', function (string $defaultQueue): void {
    config(['queue.connections.database.queue' => $defaultQueue]);

    MatchSpecialistsJob::dispatch(Order::factory()->create())->afterCommit();

    [$queue, $job] = queuePriorityStoredJob();

    expect($queue)->toBe($defaultQueue)
        ->and($job)->toBeInstanceOf(MatchSpecialistsJob::class);
})->with(['default', 'renamed']);

it('keeps rating recalculation on the default queue', function (): void {
    config(['queue.connections.database.queue' => 'default']);

    RecalculateSpecialistRating::dispatch('specialist-1');

    expect(queuePriorityStoredJob()[0])->toBe('default');
});

it('runs the worker over every queue in priority order', function (): void {
    $script = (string) file_get_contents(base_path('docker/start-worker.sh'));

    expect(preg_match('/^\s*--queue="([^"]+)"/m', $script, $matches))->toBe(1);

    $queues = explode(',', $matches[1]);

    // Средняя — очередь по умолчанию, её имя меняет REDIS_QUEUE (config/queue.php).
    expect($queues)->toBe(['high', '${REDIS_QUEUE-default}', 'low']);

    $names = array_values((new ReflectionClass(QueueName::class))->getConstants());

    expect(array_diff($names, $queues))->toBeEmpty('Очередь из QueueName не обслуживается воркером');
});
