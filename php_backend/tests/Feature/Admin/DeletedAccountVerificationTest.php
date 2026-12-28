<?php

declare(strict_types=1);

use App\Modules\Auth\Models\User;
use App\Modules\Auth\Services\AccountService;
use App\Support\Admin\AdminAction;
use Laravel\Sanctum\Sanctum;
use Tests\Feature\Specialist\Support\CreatesMasters;

/*
| Мастер удалил аккаунт: имена стёрты, строки в проверках нет, а решение
| с устаревшей страницы получает 404, а не 500.
*/

it('drops a deleted master from the verification list', function (string $action, array $payload): void {
    $profile = CreatesMasters::make([
        'telegram_username' => 'usto_ali',
        'socials_added_at' => now(),
        'is_verified_passport' => true,
    ]);

    app(AccountService::class)->deleteAccount($profile->user);

    Sanctum::actingAs(User::factory()->admin()->create(), ['panel']);

    $this->getJson('/api/v1/admin/verifications')->assertOk()->assertJsonPath('meta.total', 0);
    $this->postJson("/api/v1/admin/verifications/{$profile->user_id}/{$action}", $payload)->assertNotFound();

    expect(AdminAction::query()->count())->toBe(0);
})->with([
    'reject' => ['reject', ['reason' => 'Аккаунт удалён']],
    'approve' => ['approve', []],
]);
