<?php

declare(strict_types=1);

use App\Enums\VerificationStatus;
use App\Modules\Auth\Models\User;
use App\Modules\Auth\Services\AccountService;
use App\Modules\Verification\Models\PassportVerification;
use App\Support\Admin\AdminAction;
use Illuminate\Support\Facades\Storage;

/*
| Мастер подал паспорт и удалил аккаунт: заявка остаётся в очереди модерации.
| Решение по ней сохранялось, но панель получала 500, а журнал — ничего.
*/

it('closes the verification of a deleted account without an error', function (string $action, array $payload, string $logged, VerificationStatus $status): void {
    Storage::fake('private_kyc');

    $admin = User::factory()->admin()->create();
    $token = $admin->createToken('admin-panel', ['panel'])->plainTextToken;
    $master = User::factory()->specialist()->create();
    $verification = PassportVerification::factory()->create(['user_id' => $master->id]);

    app(AccountService::class)->deleteAccount($master);

    $this->postJson("/api/v1/admin/verifications/{$verification->id}/{$action}", $payload, ['Authorization' => 'Bearer '.$token])
        ->assertOk();

    expect($verification->fresh()->status)->toBe($status)
        ->and(AdminAction::query()->where('action', $logged)->where('target_id', $verification->id)->count())->toBe(1);
})->with([
    'reject' => ['reject', ['reason' => 'Аккаунт удалён'], 'kyc.reject', VerificationStatus::Rejected],
    'approve' => ['approve', [], 'kyc.approve', VerificationStatus::Approved],
]);
