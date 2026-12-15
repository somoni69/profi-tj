<?php

declare(strict_types=1);

use App\Enums\ReportReason;
use App\Enums\ReportStatus;
use App\Modules\Auth\Models\User;
use App\Modules\Orders\Models\Order;
use App\Modules\Reviews\Models\Report;
use App\Modules\Reviews\Models\Review;
use Illuminate\Support\Str;
use Laravel\Sanctum\Sanctum;

/*
| Wave-2 (агент H): POST /reports — UGC-жалобы (Guideline 1.2):
| morph user|order|review, валидация цели, запрет жалобы на себя.
*/

it('creates a pending report on a user', function (): void {
    $reporter = User::factory()->create();
    $target = User::factory()->specialist()->create();

    Sanctum::actingAs($reporter);

    $this->postJson('/api/v1/reports', [
        'reportable_type' => 'user',
        'reportable_id' => $target->id,
        'reason' => 'fraud',
        'comment' => 'Требует предоплату мимо платформы',
    ])
        ->assertCreated()
        ->assertJsonPath('data.status', 'pending')
        ->assertJsonPath('data.reportable_type', 'user')
        ->assertJsonPath('data.reason', 'fraud');

    $report = Report::query()->first();

    expect($report)->not->toBeNull()
        ->and($report->reporter_id)->toBe($reporter->id)
        ->and($report->reportable_id)->toBe($target->id)
        ->and($report->status)->toBe(ReportStatus::Pending)
        ->and($report->reason)->toBe(ReportReason::Fraud);
});

it('creates reports on orders and reviews', function (string $type): void {
    $reporter = User::factory()->create();

    $target = $type === 'order'
        ? Order::factory()->create()
        : Review::factory()->create();

    Sanctum::actingAs($reporter);

    $this->postJson('/api/v1/reports', [
        'reportable_type' => $type,
        'reportable_id' => $target->id,
        'reason' => 'spam',
    ])->assertCreated();

    expect(Report::query()->where('reportable_type', $type)->where('reportable_id', $target->id)->exists())->toBeTrue();
})->with(['order', 'review']);

it('rejects an unknown reportable type', function (): void {
    Sanctum::actingAs(User::factory()->create());

    $this->postJson('/api/v1/reports', [
        'reportable_type' => 'chat',
        'reportable_id' => (string) Str::uuid7(),
        'reason' => 'spam',
    ])->assertStatus(422)->assertJsonValidationErrors('reportable_type');
});

it('returns 404 for a valid but non-existing target (no existence oracle)', function (): void {
    Sanctum::actingAs(User::factory()->create());

    $this->postJson('/api/v1/reports', [
        'reportable_type' => 'user',
        'reportable_id' => (string) Str::uuid7(),
        'reason' => 'abuse',
    ])
        ->assertNotFound()
        ->assertJsonPath('message', 'Объект жалобы не найден.');

    expect(Report::query()->count())->toBe(0);
});

it('returns 404 for a non-existing target to a guest as well', function (): void {
    $this->postJson('/api/v1/reports', [
        'reportable_type' => 'order',
        'reportable_id' => (string) Str::uuid7(),
        'reason' => 'spam',
    ])
        ->assertNotFound()
        ->assertJsonPath('message', 'Объект жалобы не найден.');

    expect(Report::query()->count())->toBe(0);
});

it('rejects a malformed target id with 422 before touching the database', function (): void {
    $this->postJson('/api/v1/reports', [
        'reportable_type' => 'user',
        'reportable_id' => 'not-a-uuid',
        'reason' => 'spam',
    ])->assertStatus(422)->assertJsonValidationErrors('reportable_id');

    expect(Report::query()->count())->toBe(0);
});

it('forbids reporting yourself', function (): void {
    $user = User::factory()->create();

    Sanctum::actingAs($user);

    $this->postJson('/api/v1/reports', [
        'reportable_type' => 'user',
        'reportable_id' => $user->id,
        'reason' => 'other',
    ])->assertStatus(422)->assertJsonValidationErrors('reportable_id');

    expect(Report::query()->count())->toBe(0);
});

it('forbids reporting your own review', function (): void {
    $client = User::factory()->create();
    $review = Review::factory()->create(['client_id' => $client->id]);

    Sanctum::actingAs($client);

    $this->postJson('/api/v1/reports', [
        'reportable_type' => 'review',
        'reportable_id' => $review->id,
        'reason' => 'spam',
    ])->assertStatus(422);
});

it('validates reason and comment', function (): void {
    Sanctum::actingAs(User::factory()->create());
    $target = User::factory()->create();

    $this->postJson('/api/v1/reports', [
        'reportable_type' => 'user',
        'reportable_id' => $target->id,
        'reason' => 'rude',
    ])->assertStatus(422)->assertJsonValidationErrors('reason');

    $this->postJson('/api/v1/reports', [
        'reportable_type' => 'user',
        'reportable_id' => $target->id,
        'reason' => 'spam',
        'comment' => str_repeat('я', 2001),
    ])->assertStatus(422)->assertJsonValidationErrors('comment');
});

it('creates a report with a real token on the public endpoint and records the reporter', function (): void {
    $reporter = User::factory()->create();
    $target = User::factory()->specialist()->create();
    $token = $reporter->createToken('test')->plainTextToken;

    $this->withHeaders(['Authorization' => 'Bearer '.$token])
        ->postJson('/api/v1/reports', [
            'reportable_type' => 'user',
            'reportable_id' => $target->id,
            'reason' => 'fraud',
        ])
        ->assertCreated();

    expect(Report::query()->first()->reporter_id)->toBe($reporter->id);
});

it('forbids reporting yourself with a real token', function (): void {
    $user = User::factory()->create();
    $token = $user->createToken('test')->plainTextToken;

    $this->withHeaders(['Authorization' => 'Bearer '.$token])
        ->postJson('/api/v1/reports', [
            'reportable_type' => 'user',
            'reportable_id' => $user->id,
            'reason' => 'other',
        ])
        ->assertStatus(422)
        ->assertJsonValidationErrors('reportable_id');

    expect(Report::query()->count())->toBe(0);
});

it('allows a guest to report (store review requirement)', function (): void {
    $target = User::factory()->create();

    $this->postJson('/api/v1/reports', [
        'reportable_type' => 'user',
        'reportable_id' => $target->id,
        'reason' => 'fraud',
        'comment' => 'Подозрительная анкета',
    ])->assertCreated();

    expect(Report::query()->first()->reporter_id)->toBeNull();
});

it('rate-limits reports by IP', function (): void {
    $target = User::factory()->create();

    foreach (range(1, 10) as $i) {
        $this->postJson('/api/v1/reports', [
            'reportable_type' => 'user',
            'reportable_id' => $target->id,
            'reason' => 'spam',
        ])->assertCreated();
    }

    $this->postJson('/api/v1/reports', [
        'reportable_type' => 'user',
        'reportable_id' => $target->id,
        'reason' => 'spam',
    ])->assertStatus(429);
});

it('rate-limits reports on one object even when the IP changes', function (): void {
    $target = User::factory()->create();

    foreach (range(1, 15) as $i) {
        $this->withServerVariables(['REMOTE_ADDR' => "10.2.0.{$i}"])
            ->postJson('/api/v1/reports', [
                'reportable_type' => 'user',
                'reportable_id' => $target->id,
                'reason' => 'spam',
            ])->assertCreated();
    }

    $this->withServerVariables(['REMOTE_ADDR' => '10.2.0.16'])
        ->postJson('/api/v1/reports', [
            'reportable_type' => 'user',
            'reportable_id' => $target->id,
            'reason' => 'spam',
        ])->assertStatus(429);
});
