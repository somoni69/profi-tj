<?php

declare(strict_types=1);

use App\Modules\Auth\Events\AccountDeleted;
use App\Modules\Auth\Models\User;
use App\Modules\Verification\Listeners\DeleteKycPhotosOnAccountDeleted;
use App\Modules\Verification\Models\PassportVerification;
use Illuminate\Contracts\Filesystem\Filesystem;
use Illuminate\Support\Facades\Storage;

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
