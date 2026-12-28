<?php

declare(strict_types=1);

use App\Modules\Auth\Events\AccountDeleted;
use App\Modules\Auth\Jobs\FinishAccountDeletionJob;
use App\Modules\Auth\Models\User;
use App\Modules\Auth\Services\AccountService;
use Illuminate\Support\Facades\Event;
use Illuminate\Support\Facades\Queue;
use Laravel\Sanctum\Sanctum;
use Tests\Feature\Auth\Support\FakeWalletService;

/*
| Слушатели AccountDeleted идут подряд. Упавший слушатель не должен ни вернуть
| пользователю 500, ни оставить удаление недоделанным: событие повторяет очередь.
*/

it('confirms the deletion and queues a retry when a listener fails', function (): void {
    Queue::fake();
    FakeWalletService::bind();
    Event::listen(AccountDeleted::class, function (AccountDeleted $event): void {
        throw new RuntimeException('listener down');
    });

    $user = User::factory()->create();
    Sanctum::actingAs($user);

    $this->deleteJson('/api/v1/auth/account')->assertNoContent();

    expect(User::withTrashed()->findOrFail($user->id)->status->value)->toBe('deleted');

    Queue::assertPushed(FinishAccountDeletionJob::class, 1);
    Queue::assertPushed(
        FinishAccountDeletionJob::class,
        fn (FinishAccountDeletionJob $job): bool => $job->userId === $user->id,
    );
});

it('does not queue a retry when every listener succeeds', function (): void {
    Queue::fake();
    FakeWalletService::bind();

    app(AccountService::class)->deleteAccount(User::factory()->create());

    Queue::assertNotPushed(FinishAccountDeletionJob::class);
});

it('delivers the event again to the listener that failed', function (): void {
    FakeWalletService::bind();
    $calls = 0;

    Event::listen(AccountDeleted::class, function (AccountDeleted $event) use (&$calls): void {
        $calls++;

        if ($calls === 1) {
            throw new RuntimeException('listener down');
        }
    });

    // Очередь sync: повтор выполняется сразу.
    app(AccountService::class)->deleteAccount(User::factory()->create());

    expect($calls)->toBe(2);
});

it('confirms the deletion even when the retry fails too', function (): void {
    FakeWalletService::bind();
    Event::listen(AccountDeleted::class, function (AccountDeleted $event): void {
        throw new RuntimeException('listener down');
    });

    Sanctum::actingAs(User::factory()->create());

    $this->deleteJson('/api/v1/auth/account')->assertNoContent();
});

it('leaves an account that is not deleted alone', function (): void {
    Event::fake([AccountDeleted::class]);

    (new FinishAccountDeletionJob(User::factory()->create()->id))->handle();

    Event::assertNotDispatched(AccountDeleted::class);
});
