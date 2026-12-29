<?php

declare(strict_types=1);

use App\Enums\ReportStatus;
use App\Modules\Auth\Models\User;
use App\Modules\Billing\Models\Purchase;
use App\Modules\Reviews\Models\Report;
use App\Modules\Reviews\Models\Review;
use Illuminate\Support\Facades\Queue;
use Laravel\Sanctum\Sanctum;
use Tests\Feature\Specialist\Support\CreatesMasters;

/*
| Одобрение мастеров, подтверждение оплат и скрытие отзывов в панели.
*/

beforeEach(function (): void {
    Queue::fake();
});

it('shows a master to clients only after approval', function (string $role): void {
    $master = CreatesMasters::make(['approved_at' => null])->user;

    $this->getJson('/api/v1/specialists')->assertOk()->assertJsonCount(0, 'data');
    $this->getJson("/api/v1/specialists/{$master->id}")->assertNotFound();

    Sanctum::actingAs(User::factory()->create(['role' => $role]), ['panel']);

    $this->getJson('/api/v1/admin/masters')
        ->assertOk()
        ->assertJsonPath('data.0.id', $master->id)
        ->assertJsonPath('data.0.status', 'pending')
        ->assertJsonPath('data.0.phone', $role === 'admin' ? $master->phone : '');

    $this->postJson("/api/v1/admin/masters/{$master->id}/approve")->assertOk();
    $this->postJson("/api/v1/admin/masters/{$master->id}/approve")->assertStatus(422);

    $this->getJson('/api/v1/specialists')->assertOk()->assertJsonPath('data.0.id', $master->id);
})->with(['admin', 'moderator']);

it('hides a declined master and queues the profile again after an edit', function (): void {
    $master = CreatesMasters::make()->user;

    Sanctum::actingAs(User::factory()->create(['role' => 'moderator']), ['panel']);
    $this->postJson("/api/v1/admin/masters/{$master->id}/decline", ['reason' => 'Нет описания'])->assertOk();
    $this->getJson("/api/v1/specialists/{$master->id}")->assertNotFound();

    Sanctum::actingAs($master);
    $this->getJson('/api/v1/specialist/profile')
        ->assertOk()
        ->assertJsonPath('data.approval_status', 'declined')
        ->assertJsonPath('data.decline_reason', 'Нет описания');

    $this->putJson('/api/v1/specialist/profile', ['bio' => 'Чиню краны 10 лет'])
        ->assertOk()
        ->assertJsonPath('data.approval_status', 'pending');
});

it('confirms purchases for admins only', function (): void {
    $purchase = Purchase::factory()->create(['user_id' => CreatesMasters::make()->user_id]);

    Sanctum::actingAs(User::factory()->create(['role' => 'moderator']), ['panel']);
    $this->postJson("/api/v1/admin/purchases/{$purchase->id}/paid")->assertForbidden();

    Sanctum::actingAs(User::factory()->admin()->create(), ['panel']);
    $this->postJson("/api/v1/admin/purchases/{$purchase->id}/paid")->assertOk();
    $this->postJson("/api/v1/admin/purchases/{$purchase->id}/paid")->assertStatus(422);

    expect(CreatesMasters::responsesLeft($purchase->user_id))->toBe(10);
});

it('hides a reported review and removes it from the rating', function (): void {
    $master = CreatesMasters::make()->user;
    Review::factory()->create(['specialist_id' => $master->id, 'rating' => 5]);
    $bad = Review::factory()->create(['specialist_id' => $master->id, 'rating' => 1]);
    $report = Report::factory()->create(['reportable_type' => 'review', 'reportable_id' => $bad->id]);

    Sanctum::actingAs(User::factory()->admin()->create(), ['panel']);
    $this->postJson("/api/v1/admin/reports/{$report->id}/hide-review")->assertOk();

    expect($report->fresh()->status)->toBe(ReportStatus::Resolved)
        ->and($bad->fresh()->hidden_at)->not->toBeNull();

    $this->getJson("/api/v1/specialists/{$master->id}/reviews")
        ->assertOk()
        ->assertJsonCount(1, 'data')
        ->assertJsonPath('data.0.rating', 5);
});

it('hides the reviews of a master who is not shown to clients', function (array $profile, array $user): void {
    $master = CreatesMasters::make($profile, $user)->user;
    Review::factory()->create(['specialist_id' => $master->id]);

    $this->getJson("/api/v1/specialists/{$master->id}/reviews")->assertNotFound();
})->with([
    'ждёт проверки' => [['approved_at' => null], []],
    'заблокирован' => [[], ['status' => 'blocked']],
]);

it('approves the masters who worked before the review was introduced', function (): void {
    $pending = CreatesMasters::make(['approved_at' => null]);
    $declined = CreatesMasters::make(['approved_at' => null, 'declined_at' => now(), 'decline_reason' => 'Чужие фото']);
    $blocked = CreatesMasters::make(['approved_at' => null]);
    $blocked->user->forceFill(['status' => 'blocked'])->save();
    $approvedAt = now()->subDay()->startOfSecond();
    $approved = CreatesMasters::make(['approved_at' => $approvedAt]);

    (require database_path('migrations/2026_12_29_000004_approve_existing_masters.php'))->up();

    expect($pending->refresh()->approvalStatus())->toBe('approved')
        ->and($declined->refresh()->approvalStatus())->toBe('declined')
        ->and($blocked->refresh()->approvalStatus())->toBe('pending')
        ->and($approved->refresh()->approved_at->equalTo($approvedAt))->toBeTrue();
});
