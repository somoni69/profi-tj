<?php

declare(strict_types=1);

use App\Enums\VerificationStatus;
use App\Filament\Resources\PassportVerificationResource\Pages\ListPassportVerifications;
use App\Filament\Resources\PassportVerificationResource\Pages\ViewPassportVerification;
use App\Filament\Support\KycPhoto;
use App\Filament\Support\PassportDecision;
use App\Modules\Auth\Models\User;
use App\Modules\Specialist\Models\SpecialistProfile;
use App\Modules\Verification\Models\PassportVerification;
use App\Support\Contracts\PushNotifierInterface;
use Illuminate\Support\Facades\Storage;
use Livewire\Livewire;
use Tests\Feature\Admin\FakePushNotifier;

/*
| Главная модерация: KYC-заявки. Одобрить → бейдж + пуш; отклонить →
| обязательная причина + пуш; повторное решение запрещено.
*/

beforeEach(function () {
    Storage::fake('private_kyc');

    $this->admin = User::factory()->admin()->create();
    $this->actingAs($this->admin);

    $this->push = new FakePushNotifier;
    $this->app->instance(PushNotifierInterface::class, $this->push);
});

function makePendingVerification(): PassportVerification
{
    $master = User::factory()->specialist()->create();
    SpecialistProfile::factory()->create(['user_id' => $master->id]);

    return PassportVerification::factory()->create(['user_id' => $master->id]);
}

it('approves a pending verification, sets the badge and sends push', function () {
    $verification = makePendingVerification();

    Livewire::test(ListPassportVerifications::class)
        ->callTableAction('approve', $verification)
        ->assertNotified();

    $fresh = $verification->fresh();

    expect($fresh->status)->toBe(VerificationStatus::Approved)
        ->and($fresh->reviewed_by)->toBe($this->admin->id)
        ->and($fresh->reviewed_at)->not->toBeNull()
        ->and($fresh->user->specialistProfile->is_verified_passport)->toBeTrue();

    expect($this->push->sent)->toHaveCount(1)
        ->and($this->push->sent[0]['user_id'])->toBe($verification->user_id)
        ->and($this->push->sent[0]['title'])->toBe('Паспорт проверен');
});

it('creates the specialist profile with badge when approving without one', function () {
    $master = User::factory()->specialist()->create();
    $verification = PassportVerification::factory()->create(['user_id' => $master->id]);

    Livewire::test(ListPassportVerifications::class)
        ->callTableAction('approve', $verification);

    expect(SpecialistProfile::query()->where('user_id', $master->id)->exists())->toBeTrue()
        ->and($master->fresh()->specialistProfile->is_verified_passport)->toBeTrue();
});

it('rejects with a reason and pushes the reason to the master', function () {
    $verification = makePendingVerification();

    Livewire::test(ListPassportVerifications::class)
        ->callTableAction('reject', $verification, data: [
            'rejection_reason' => 'Фото паспорта размыто',
        ])
        ->assertNotified();

    $fresh = $verification->fresh();

    expect($fresh->status)->toBe(VerificationStatus::Rejected)
        ->and($fresh->rejection_reason)->toBe('Фото паспорта размыто')
        ->and($fresh->reviewed_by)->toBe($this->admin->id)
        ->and($fresh->reviewed_at)->not->toBeNull()
        ->and($fresh->user->specialistProfile->is_verified_passport)->toBeFalse();

    expect($this->push->sent)->toHaveCount(1)
        ->and($this->push->sent[0]['body'])->toContain('Фото паспорта размыто');
});

it('requires a rejection reason', function () {
    $verification = makePendingVerification();

    Livewire::test(ListPassportVerifications::class)
        ->callTableAction('reject', $verification)
        ->assertHasErrors(['mountedTableActionsData.0.rejection_reason']);

    expect($verification->fresh()->status)->toBe(VerificationStatus::Pending)
        ->and($this->push->sent)->toBe([]);
});

it('forbids a second decision on an already approved verification', function () {
    $reviewer = User::factory()->admin()->create();
    $verification = makePendingVerification();
    $verification->update([
        'status' => VerificationStatus::Approved,
        'reviewed_by' => $reviewer->id,
        'reviewed_at' => now()->subHour(),
    ]);

    Livewire::test(ViewPassportVerification::class, ['record' => $verification->id])
        ->callAction('approve')
        ->assertNotified();

    $fresh = $verification->fresh();

    expect($fresh->status)->toBe(VerificationStatus::Approved)
        ->and($fresh->reviewed_by)->toBe($reviewer->id)
        ->and($this->push->sent)->toBe([]);
});

it('forbids rejecting an already rejected verification', function () {
    $verification = makePendingVerification();
    $verification->update([
        'status' => VerificationStatus::Rejected,
        'rejection_reason' => 'Старая причина',
        'reviewed_by' => $this->admin->id,
        'reviewed_at' => now()->subHour(),
    ]);

    expect(PassportDecision::reject($verification, 'Новая причина'))->toBeFalse();

    $fresh = $verification->fresh();

    expect($fresh->rejection_reason)->toBe('Старая причина')
        ->and($this->push->sent)->toBe([]);
});

it('does not fail the decision when push notifier is not bound', function () {
    // Биндинг PushNotifierInterface даёт модуль D; до его появления
    // решение по заявке всё равно должно сохраняться.
    $this->app->offsetUnset(PushNotifierInterface::class);

    $verification = makePendingVerification();

    expect(PassportDecision::approve($verification))->toBeTrue()
        ->and($verification->fresh()->status)->toBe(VerificationStatus::Approved);
});

it('builds kyc photo urls with a local fallback and a placeholder for missing keys', function () {
    Storage::disk('private_kyc')->put('kyc/test.jpg', 'fake-image');

    // local fake-диск: temporaryUrl недоступен → fallback без исключения.
    expect(KycPhoto::url('kyc/test.jpg'))->toBeString()
        ->and(KycPhoto::url(null))->toBeNull()
        ->and(KycPhoto::html(null, 'Паспорт')->toHtml())->toContain('недоступно');
});

it('never falls back to a public url in a production environment', function () {
    Storage::disk('private_kyc')->put('kyc/test.jpg', 'fake-image');
    config(['filesystems.disks.private_kyc.driver' => 'local']);
    $this->app->detectEnvironment(fn () => 'production');

    expect(KycPhoto::url('kyc/test.jpg'))->toBeNull()
        ->and(KycPhoto::html('kyc/test.jpg', 'Паспорт')->toHtml())->toContain('недоступно');
});
