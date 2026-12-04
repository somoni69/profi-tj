<?php

declare(strict_types=1);

use App\Modules\Auth\Events\AccountDeleted;
use App\Modules\Auth\Models\User;
use App\Modules\Verification\Models\PassportVerification;
use Illuminate\Support\Facades\Event;
use Illuminate\Support\Facades\Storage;

/*
| Идемпотентность listener'а KYC при повторной доставке AccountDeleted
| (аудит B-L8): фото удаляются один раз, повтор — без ошибок.
*/

it('deletes kyc photos once when AccountDeleted is delivered twice', function (): void {
    Storage::fake('private_kyc');

    $specialist = User::factory()->specialist()->create();
    $verification = PassportVerification::factory()->for($specialist, 'user')->create();

    Storage::disk('private_kyc')->put($verification->passport_front_s3_key, 'front');
    Storage::disk('private_kyc')->put($verification->passport_selfie_s3_key, 'selfie');

    Event::dispatch(new AccountDeleted($specialist));
    Event::dispatch(new AccountDeleted($specialist));

    Storage::disk('private_kyc')->assertMissing($verification->passport_front_s3_key);
    Storage::disk('private_kyc')->assertMissing($verification->passport_selfie_s3_key);

    $fresh = $verification->fresh();

    // Запись остаётся как история модерации, ключи обнулены.
    expect($fresh)->not->toBeNull()
        ->and($fresh->passport_front_s3_key)->toBeNull()
        ->and($fresh->passport_selfie_s3_key)->toBeNull();
});

it('keeps the anonymized kyc record stable on a repeated delivery', function (): void {
    Storage::fake('private_kyc');

    $specialist = User::factory()->specialist()->create();
    $verification = PassportVerification::factory()->for($specialist, 'user')->create();

    Event::dispatch(new AccountDeleted($specialist));

    $afterFirst = $verification->fresh();

    Event::dispatch(new AccountDeleted($specialist));

    $afterSecond = $verification->fresh();

    expect($afterSecond->passport_front_s3_key)->toBeNull()
        ->and($afterSecond->passport_selfie_s3_key)->toBeNull()
        ->and($afterSecond->updated_at->equalTo($afterFirst->updated_at))->toBeTrue();
});
