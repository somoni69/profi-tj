<?php

declare(strict_types=1);

use App\Modules\Auth\Models\User;
use App\Modules\Verification\Listeners\DeleteKycPhotosOnAccountDeleted;
use App\Modules\Verification\Models\PassportVerification;
use Illuminate\Database\UniqueConstraintViolationException;
use Illuminate\Support\Facades\Storage;
use Laravel\Sanctum\Sanctum;

/*
| Паспорта больше не принимаем. Старые фото лежат в private_kyc и удаляются
| вместе с аккаунтом.
*/

beforeEach(function (): void {
    Storage::fake('private_kyc');
});

it('no longer accepts passports', function (): void {
    Sanctum::actingAs(User::factory()->specialist()->create());

    $this->postJson('/api/v1/verification/passport')->assertNotFound();
    $this->getJson('/api/v1/verification/status')->assertNotFound();
});

it('allows only one verification row per master (unique user_id)', function (): void {
    $specialist = User::factory()->specialist()->create();
    PassportVerification::factory()->for($specialist, 'user')->create();

    expect(fn () => PassportVerification::factory()->for($specialist, 'user')->create())
        ->toThrow(UniqueConstraintViolationException::class);
});

it('extracts user id from object-shaped AccountDeleted events', function (): void {
    $specialist = User::factory()->specialist()->create();
    $verification = PassportVerification::factory()->for($specialist, 'user')->create();

    Storage::disk('private_kyc')->put($verification->passport_front_s3_key, 'front');
    Storage::disk('private_kyc')->put($verification->passport_selfie_s3_key, 'selfie');

    // Форма события B: объект с public User $user / string $userId.
    $listener = app(DeleteKycPhotosOnAccountDeleted::class);

    $listener->handle(new class($specialist)
    {
        public function __construct(public User $user) {}
    });

    $fresh = $verification->fresh();

    expect($fresh->passport_front_s3_key)->toBeNull()
        ->and($fresh->passport_selfie_s3_key)->toBeNull();

    Storage::disk('private_kyc')->assertMissing($verification->passport_front_s3_key);
});
