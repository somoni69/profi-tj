<?php

declare(strict_types=1);

use App\Enums\VerificationStatus;
use App\Modules\Auth\Events\AccountDeleted;
use App\Modules\Auth\Models\User;
use App\Modules\Verification\Listeners\DeleteKycPhotosOnAccountDeleted;
use App\Modules\Verification\Models\PassportVerification;
use App\Modules\Verification\Services\PassportVerificationService;
use Illuminate\Contracts\Filesystem\Filesystem;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Storage;
use Illuminate\Validation\ValidationException;

/*
| Фото паспорта не должны оставаться в бакете без ссылки из базы: после этого
| их уже никто не найдёт и не удалит.
*/

it('keeps kyc keys and fails the job when the bucket refuses to delete', function (): void {
    $master = User::factory()->specialist()->create();
    $verification = PassportVerification::factory()->for($master, 'user')->create();
    $keys = [$verification->passport_front_s3_key, $verification->passport_selfie_s3_key];

    // Диск настроен с throw = false: отказ хранилища приходит как false.
    $disk = Mockery::mock(Filesystem::class);
    $disk->shouldReceive('delete')->andReturn(false, true);
    Storage::shouldReceive('disk')->with('private_kyc')->andReturn($disk);

    $listener = app(DeleteKycPhotosOnAccountDeleted::class);

    // Исключение нужно очереди: по нему она повторит удаление.
    expect(fn () => $listener->handle(new AccountDeleted($master)))->toThrow(RuntimeException::class);

    $kept = $verification->fresh();
    expect([$kept->passport_front_s3_key, $kept->passport_selfie_s3_key])->toBe($keys);

    $listener->handle(new AccountDeleted($master));

    $erased = $verification->fresh();
    expect($erased->passport_front_s3_key)->toBeNull()
        ->and($erased->passport_selfie_s3_key)->toBeNull();
});

it('leaves no orphan passport photos when two resubmissions race', function (): void {
    Storage::fake('private_kyc');
    $disk = Storage::disk('private_kyc');

    $master = User::factory()->specialist()->create();
    $verification = PassportVerification::factory()->for($master, 'user')->create([
        'status' => VerificationStatus::Rejected,
        'rejection_reason' => 'Фото размытое',
    ]);

    // Параллельная подача успевает записать свои фото между чтением статуса
    // и записью этого запроса.
    $rival = ["kyc/{$master->id}/rival_front.jpg", "kyc/{$master->id}/rival_selfie.jpg"];
    $done = false;

    DB::connection()->beforeStartingTransaction(function () use (&$done, $disk, $rival, $verification): void {
        if ($done) {
            return;
        }

        $done = true;
        array_map(fn (string $key) => $disk->put($key, 'rival'), $rival);
        DB::table('passport_verifications')->where('id', $verification->id)->update([
            'status' => VerificationStatus::Pending->value,
            'passport_front_s3_key' => $rival[0],
            'passport_selfie_s3_key' => $rival[1],
        ]);
    });

    expect(fn () => app(PassportVerificationService::class)->submit(
        $master,
        UploadedFile::fake()->image('front.jpg'),
        UploadedFile::fake()->image('selfie.jpg'),
    ))->toThrow(ValidationException::class);

    $fresh = $verification->fresh();

    expect($done)->toBeTrue()
        ->and([$fresh->passport_front_s3_key, $fresh->passport_selfie_s3_key])->toBe($rival)
        ->and($disk->allFiles())->toEqualCanonicalizing($rival);
});
