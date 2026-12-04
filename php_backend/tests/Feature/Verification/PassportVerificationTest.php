<?php

declare(strict_types=1);

use App\Enums\VerificationStatus;
use App\Modules\Auth\Events\AccountDeleted;
use App\Modules\Auth\Models\User;
use App\Modules\Verification\Listeners\DeleteKycPhotosOnAccountDeleted;
use App\Modules\Verification\Models\PassportVerification;
use App\Modules\Verification\Services\PassportVerificationService;
use Illuminate\Database\UniqueConstraintViolationException;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Event;
use Illuminate\Support\Facades\Storage;
use Illuminate\Validation\ValidationException;
use Laravel\Sanctum\Sanctum;

/*
| Wave-2 (агент H): модуль Verification — KYC паспорта в private_kyc,
| статусы, повторная подача после rejected, анонимизация при удалении аккаунта.
*/

beforeEach(function (): void {
    Storage::fake('private_kyc');
});

function passportPayload(): array
{
    return [
        'passport_front' => UploadedFile::fake()->image('front.jpg', 800, 600),
        'passport_selfie' => UploadedFile::fake()->image('selfie.png', 600, 600),
    ];
}

it('uploads passport photos to private_kyc and creates a pending verification', function (): void {
    $specialist = User::factory()->specialist()->create();

    Sanctum::actingAs($specialist);

    $this->post('/api/v1/verification/passport', passportPayload(), ['Accept' => 'application/json'])
        ->assertOk()
        ->assertJsonPath('data.status', 'pending');

    $verification = PassportVerification::query()->first();

    expect($verification)->not->toBeNull()
        ->and($verification->user_id)->toBe($specialist->id)
        ->and($verification->status)->toBe(VerificationStatus::Pending)
        ->and($verification->passport_front_s3_key)->toStartWith('kyc/'.$specialist->id.'/')
        ->and($verification->passport_selfie_s3_key)->toStartWith('kyc/'.$specialist->id.'/');

    Storage::disk('private_kyc')->assertExists($verification->passport_front_s3_key);
    Storage::disk('private_kyc')->assertExists($verification->passport_selfie_s3_key);
});

it('rejects a second submission while pending', function (): void {
    $specialist = User::factory()->specialist()->create();
    PassportVerification::factory()->for($specialist, 'user')->create([
        'status' => VerificationStatus::Pending,
    ]);

    Sanctum::actingAs($specialist);

    $this->post('/api/v1/verification/passport', passportPayload(), ['Accept' => 'application/json'])
        ->assertStatus(422);

    expect(PassportVerification::query()->count())->toBe(1);
});

it('allows only one verification row per master (unique user_id)', function (): void {
    $specialist = User::factory()->specialist()->create();
    PassportVerification::factory()->for($specialist, 'user')->create();

    // Гонка двух параллельных POST: вторую запись отсекает БД, а не проверка
    // в сервисе, которая читает состояние до вставки.
    expect(fn () => PassportVerification::factory()->for($specialist, 'user')->create())
        ->toThrow(UniqueConstraintViolationException::class);
});

it('rejects a submission when already approved', function (): void {
    $specialist = User::factory()->specialist()->create();
    PassportVerification::factory()->for($specialist, 'user')->create([
        'status' => VerificationStatus::Approved,
    ]);

    Sanctum::actingAs($specialist);

    $this->post('/api/v1/verification/passport', passportPayload(), ['Accept' => 'application/json'])
        ->assertStatus(422);
});

it('allows resubmission after rejection and removes old photos', function (): void {
    $specialist = User::factory()->specialist()->create();

    $oldFront = 'kyc/'.$specialist->id.'/old_front.jpg';
    $oldSelfie = 'kyc/'.$specialist->id.'/old_selfie.jpg';
    Storage::disk('private_kyc')->put($oldFront, 'old-front');
    Storage::disk('private_kyc')->put($oldSelfie, 'old-selfie');

    $verification = PassportVerification::factory()->for($specialist, 'user')->create([
        'status' => VerificationStatus::Rejected,
        'rejection_reason' => 'Фото размытое',
        'passport_front_s3_key' => $oldFront,
        'passport_selfie_s3_key' => $oldSelfie,
        'reviewed_by' => User::factory()->admin()->create()->id,
        'reviewed_at' => now()->subDay(),
    ]);

    Sanctum::actingAs($specialist);

    $this->post('/api/v1/verification/passport', passportPayload(), ['Accept' => 'application/json'])
        ->assertOk()
        ->assertJsonPath('data.status', 'pending');

    $fresh = $verification->fresh();

    expect($fresh->status)->toBe(VerificationStatus::Pending)
        ->and($fresh->rejection_reason)->toBeNull()
        ->and($fresh->reviewed_by)->toBeNull()
        ->and($fresh->reviewed_at)->toBeNull()
        ->and($fresh->passport_front_s3_key)->not->toBe($oldFront)
        ->and(PassportVerification::query()->count())->toBe(1);

    Storage::disk('private_kyc')->assertMissing($oldFront);
    Storage::disk('private_kyc')->assertMissing($oldSelfie);
    Storage::disk('private_kyc')->assertExists($fresh->passport_front_s3_key);
    Storage::disk('private_kyc')->assertExists($fresh->passport_selfie_s3_key);
});

it('forbids passport submission for non-specialists', function (): void {
    Sanctum::actingAs(User::factory()->create()); // client, не активирован

    $this->post('/api/v1/verification/passport', passportPayload(), ['Accept' => 'application/json'])
        ->assertForbidden();
});

it('validates passport files mime and size', function (): void {
    Sanctum::actingAs(User::factory()->specialist()->create());

    // Не jpeg/png.
    $this->post('/api/v1/verification/passport', [
        'passport_front' => UploadedFile::fake()->create('doc.pdf', 100, 'application/pdf'),
        'passport_selfie' => UploadedFile::fake()->image('selfie.jpg'),
    ], ['Accept' => 'application/json'])->assertStatus(422)->assertJsonValidationErrors('passport_front');

    // Больше 5 МБ.
    $this->post('/api/v1/verification/passport', [
        'passport_front' => UploadedFile::fake()->image('big.jpg')->size(6000),
        'passport_selfie' => UploadedFile::fake()->image('selfie.jpg'),
    ], ['Accept' => 'application/json'])->assertStatus(422)->assertJsonValidationErrors('passport_front');

    // Отсутствует selfie.
    $this->post('/api/v1/verification/passport', [
        'passport_front' => UploadedFile::fake()->image('front.jpg'),
    ], ['Accept' => 'application/json'])->assertStatus(422)->assertJsonValidationErrors('passport_selfie');

    expect(PassportVerification::query()->count())->toBe(0);
});

it('derives the KYC file extension from the mime type, not the client filename (B-M11)', function (): void {
    $specialist = User::factory()->specialist()->create();

    Sanctum::actingAs($specialist);

    // Клиент прислал файлы с чужими расширениями, но валидным содержимым.
    $this->post('/api/v1/verification/passport', [
        'passport_front' => UploadedFile::fake()->image('passport.svg', 800, 600)->mimeType('image/jpeg'),
        'passport_selfie' => UploadedFile::fake()->image('x.svg', 600, 600)->mimeType('image/png'),
    ], ['Accept' => 'application/json'])->assertOk();

    $verification = PassportVerification::query()->firstOrFail();

    expect($verification->passport_front_s3_key)->toEndWith('.jpg')
        ->and($verification->passport_selfie_s3_key)->toEndWith('.png')
        ->and($verification->passport_front_s3_key)->not->toContain('.svg')
        ->and($verification->passport_selfie_s3_key)->not->toContain('.svg');

    Storage::disk('private_kyc')->assertExists($verification->passport_front_s3_key);
    Storage::disk('private_kyc')->assertExists($verification->passport_selfie_s3_key);
});

it('rejects a passport upload whose client name is a php script', function (): void {
    Sanctum::actingAs(User::factory()->specialist()->create());

    $this->post('/api/v1/verification/passport', [
        'passport_front' => UploadedFile::fake()->image('passport.php', 800, 600)->mimeType('image/jpeg'),
        'passport_selfie' => UploadedFile::fake()->image('selfie.jpg', 600, 600)->mimeType('image/jpeg'),
    ], ['Accept' => 'application/json'])->assertStatus(422)->assertJsonValidationErrors('passport_front');

    expect(PassportVerification::query()->count())->toBe(0);
    expect(Storage::disk('private_kyc')->allFiles())->toBe([]);
});

it('refuses to store a KYC file whose mime is outside the whitelist (B-M11)', function (): void {
    $specialist = User::factory()->specialist()->create();

    $service = app(PassportVerificationService::class);

    expect(fn (): PassportVerification => $service->submit(
        $specialist,
        UploadedFile::fake()->create('front.webp', 10, 'image/webp'),
        UploadedFile::fake()->image('selfie.jpg', 600, 600)->mimeType('image/jpeg'),
    ))->toThrow(ValidationException::class);

    // Ничего не записано: ни файл, ни запись в БД.
    expect(PassportVerification::query()->count())->toBe(0);
    expect(Storage::disk('private_kyc')->allFiles())->toBe([]);
});

it('returns verification status none, pending and rejected with reason', function (): void {
    $specialist = User::factory()->specialist()->create();

    Sanctum::actingAs($specialist);

    $this->getJson('/api/v1/verification/status')
        ->assertOk()
        ->assertJsonPath('data.status', 'none');

    $verification = PassportVerification::factory()->for($specialist, 'user')->create([
        'status' => VerificationStatus::Pending,
    ]);

    $this->getJson('/api/v1/verification/status')
        ->assertOk()
        ->assertJsonPath('data.status', 'pending');

    $verification->update([
        'status' => VerificationStatus::Rejected,
        'rejection_reason' => 'Нечитаемое фото паспорта',
    ]);

    $this->getJson('/api/v1/verification/status')
        ->assertOk()
        ->assertJsonPath('data.status', 'rejected')
        ->assertJsonPath('data.rejection_reason', 'Нечитаемое фото паспорта');
});

it('requires authentication for verification endpoints', function (): void {
    $this->getJson('/api/v1/verification/status')->assertUnauthorized();
    $this->post('/api/v1/verification/passport', passportPayload(), ['Accept' => 'application/json'])->assertUnauthorized();
});

it('deletes kyc photos and anonymizes the record on AccountDeleted', function (): void {
    $specialist = User::factory()->specialist()->create();

    Sanctum::actingAs($specialist);
    $this->post('/api/v1/verification/passport', passportPayload(), ['Accept' => 'application/json'])->assertOk();

    $verification = PassportVerification::query()->first();
    $frontKey = $verification->passport_front_s3_key;
    $selfieKey = $verification->passport_selfie_s3_key;

    // Реальное событие модуля Auth (B): public User $user.
    Event::dispatch(new AccountDeleted($specialist));

    Storage::disk('private_kyc')->assertMissing($frontKey);
    Storage::disk('private_kyc')->assertMissing($selfieKey);

    $fresh = $verification->fresh();

    expect($fresh)->not->toBeNull() // запись остаётся (история модерации)
        ->and($fresh->passport_front_s3_key)->toBeNull()
        ->and($fresh->passport_selfie_s3_key)->toBeNull();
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
