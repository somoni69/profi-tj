<?php

declare(strict_types=1);

use App\Enums\VerificationStatus;
use App\Filament\Resources\PassportVerificationResource\Pages\ListPassportVerifications;
use App\Modules\Auth\Models\User;
use App\Modules\Verification\Models\PassportVerification;
use App\Support\Contracts\PushNotifierInterface;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Storage;
use Livewire\Livewire;
use Tests\Feature\Admin\FakePushNotifier;
use Tests\Feature\Specialist\Support\CreatesMasters;

/*
| M16 (аудит 27.11.2026): отзыв бейджа «Паспорт проверен» — путь, которого
| не было: reject не сбрасывал бейдж, повторная подача после approved запрещена.
*/

beforeEach(function () {
    Storage::fake('private_kyc');

    $this->actingAs(User::factory()->admin()->create());
    $this->app->instance(PushNotifierInterface::class, new FakePushNotifier);
});

it('revokes the badge and allows resubmission (M16)', function () {
    $profile = CreatesMasters::make();
    $profile->forceFill(['is_verified_passport' => true])->save();

    $verification = PassportVerification::factory()->create([
        'user_id' => $profile->user_id,
        'status' => VerificationStatus::Approved,
    ]);

    Livewire::test(ListPassportVerifications::class)
        ->filterTable('status', VerificationStatus::Approved->value)
        ->callTableAction('revoke', $verification, ['rejection_reason' => 'Поддельный документ'])
        ->assertNotified();

    expect($verification->fresh()->status)->toBe(VerificationStatus::Rejected)
        ->and($verification->fresh()->rejection_reason)->toBe('Поддельный документ')
        ->and($profile->fresh()->is_verified_passport)->toBeFalse();

    // Повторная подача после отзыва разрешена.
    $this->actingAs($profile->user, 'sanctum')
        ->postJson('/api/v1/verification/passport', [
            'passport_front' => UploadedFile::fake()->image('front.jpg'),
            'passport_selfie' => UploadedFile::fake()->image('selfie.jpg'),
        ], ['Accept' => 'application/json'])
        ->assertOk();

    expect($verification->fresh()->status)->toBe(VerificationStatus::Pending);
});

it('hides revoke for pending and rejected applications', function () {
    $pending = PassportVerification::factory()->create(['status' => VerificationStatus::Pending]);
    $rejected = PassportVerification::factory()->create(['status' => VerificationStatus::Rejected]);

    Livewire::test(ListPassportVerifications::class)
        ->assertTableActionHidden('revoke', $pending)
        ->assertTableActionHidden('revoke', $rejected);
});
