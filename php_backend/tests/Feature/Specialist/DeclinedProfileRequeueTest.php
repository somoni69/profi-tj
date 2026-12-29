<?php

declare(strict_types=1);

use App\Modules\Auth\Events\PublicProfileChanged;
use App\Modules\Auth\Services\AccountService;
use App\Modules\Catalog\Models\Category;
use App\Modules\Specialist\Models\SpecialistPortfolioItem;
use App\Modules\Specialist\Models\SpecialistProfile;
use App\Modules\Specialist\Models\SpecialistService;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Event;
use Illuminate\Support\Facades\Storage;
use Tests\Feature\Specialist\Support\CreatesMasters;

/*
| Отклонённая анкета возвращается на проверку после любой её правки.
*/

dataset('edits', [
    'услуга добавлена' => [function ($test): void {
        $test->postJson('/api/v1/specialist/services', [
            'category_id' => Category::factory()->create()->id,
            'price_from_tjs' => '50.00',
            'price_unit' => 'hour',
        ])->assertCreated();
    }],
    'услуга удалена' => [function ($test, SpecialistProfile $master): void {
        $service = SpecialistService::factory()->create(['user_id' => $master->user_id]);
        $test->deleteJson("/api/v1/specialist/services/{$service->id}")->assertNoContent();
    }],
    'фото добавлено' => [function ($test): void {
        // Готовый PNG 1×1: без расширения GD.
        $png = base64_decode('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA60e6kgAAAABJRU5ErkJggg==');
        $test->post('/api/v1/specialist/portfolio', [
            'photos' => [UploadedFile::fake()->createWithContent('a.png', $png)],
        ], ['Accept' => 'application/json'])->assertCreated();
    }],
    'фото удалено' => [function ($test, SpecialistProfile $master): void {
        $item = SpecialistPortfolioItem::factory()->create(['user_id' => $master->user_id]);
        $test->deleteJson("/api/v1/specialist/portfolio/{$item->id}")->assertNoContent();
    }],
    'имя' => [function ($test): void {
        $test->patchJson('/api/v1/auth/profile', ['name' => 'Новое Имя'])->assertOk();
    }],
    // Маршрута смены фото нет: проверяем сервис, через который она пойдёт.
    'фото профиля' => [function ($test, SpecialistProfile $master): void {
        app(AccountService::class)->updatePublicProfile($master->user, ['avatar_url' => 'https://cdn.example/new.jpg']);
    }],
]);

beforeEach(function (): void {
    Storage::fake('public_media');
});

it('queues a declined profile again after an edit', function (Closure $edit): void {
    $master = CreatesMasters::make(['approved_at' => null, 'declined_at' => now(), 'decline_reason' => 'Чужие фото']);
    $other = CreatesMasters::make(['approved_at' => null, 'declined_at' => now(), 'decline_reason' => 'Нет описания']);

    $this->actingAs($master->user, 'sanctum');
    $edit($this, $master);

    expect($master->refresh()->approvalStatus())->toBe('pending')
        ->and($master->decline_reason)->toBeNull()
        ->and($other->refresh()->approvalStatus())->toBe('declined');
})->with('edits');

it('keeps an approved profile approved after an edit', function (Closure $edit): void {
    $master = CreatesMasters::make();

    $this->actingAs($master->user, 'sanctum');
    $edit($this, $master);

    expect($master->refresh()->approvalStatus())->toBe('approved');
})->with('edits');

it('keeps a profile declined when nothing public changed', function (): void {
    Event::fake([PublicProfileChanged::class]);
    $master = CreatesMasters::make(
        ['approved_at' => null, 'declined_at' => now(), 'decline_reason' => 'Чужие фото'],
        ['name' => 'Али'],
    );
    $service = SpecialistService::factory()->create(['user_id' => $master->user_id]);
    $this->actingAs($master->user, 'sanctum');

    $this->patchJson('/api/v1/auth/profile', ['name' => 'Али'])->assertOk();
    $this->putJson('/api/v1/specialist/socials', ['instagram' => 'usto.ali', 'telegram' => null])->assertOk();
    $this->postJson('/api/v1/specialist/services', [
        'category_id' => $service->category_id,
        'price_from_tjs' => '50.00',
        'price_unit' => 'hour',
    ])->assertUnprocessable();

    Event::assertNotDispatched(PublicProfileChanged::class);
    expect($master->refresh()->approvalStatus())->toBe('declined');
});
