<?php

declare(strict_types=1);

use App\Modules\Specialist\Models\SpecialistPortfolioItem;
use Illuminate\Contracts\Filesystem\Factory as FilesystemFactory;
use Illuminate\Contracts\Filesystem\Filesystem;
use Illuminate\Http\UploadedFile;
use Tests\Feature\Specialist\Support\CreatesMasters;

/*
| M1: $photo->store() возвращает false при ошибке записи, и этот false
| сохранялся как s3_key. Загрузка теперь идёт в транзакции: при ошибке
| уже записанные объекты удаляются, строки в БД не остаются.
*/

it('does not persist a false s3_key when the disk write fails', function (): void {
    $profile = CreatesMasters::make();

    $disk = Mockery::mock(Filesystem::class);
    $disk->shouldReceive('putFileAs')->once()->andReturn(false);
    $disk->shouldReceive('delete')->andReturn(true);
    $disk->shouldReceive('url')->andReturn('http://localhost/none.jpg');

    $factory = Mockery::mock(FilesystemFactory::class);
    $factory->shouldReceive('disk')->with('public_media')->andReturn($disk);

    $this->app->instance('filesystem', $factory);

    $this->actingAs($profile->user, 'sanctum')
        ->post('/api/v1/specialist/portfolio', [
            'photos' => [UploadedFile::fake()->image('work1.jpg')],
        ], ['Accept' => 'application/json'])
        ->assertStatus(422)
        ->assertJsonValidationErrors(['photos']);

    expect(SpecialistPortfolioItem::query()->count())->toBe(0);
});

it('removes already stored objects when a later upload fails', function (): void {
    $profile = CreatesMasters::make();

    $deleted = [];

    $disk = Mockery::mock(Filesystem::class);
    $disk->shouldReceive('putFileAs')->twice()->andReturn('portfolio/ok.jpg', false);
    $disk->shouldReceive('url')->andReturn('http://localhost/ok.jpg');
    $disk->shouldReceive('delete')->andReturnUsing(function (array $keys) use (&$deleted): bool {
        $deleted = array_merge($deleted, $keys);

        return true;
    });

    $factory = Mockery::mock(FilesystemFactory::class);
    $factory->shouldReceive('disk')->with('public_media')->andReturn($disk);

    $this->app->instance('filesystem', $factory);

    $this->actingAs($profile->user, 'sanctum')
        ->post('/api/v1/specialist/portfolio', [
            'photos' => [
                UploadedFile::fake()->image('a.jpg'),
                UploadedFile::fake()->image('b.jpg'),
            ],
        ], ['Accept' => 'application/json'])
        ->assertStatus(422)
        ->assertJsonValidationErrors(['photos']);

    // Откат транзакции: ни строки, ни сироты в бакете.
    expect(SpecialistPortfolioItem::query()->count())->toBe(0)
        ->and($deleted)->toBe(['portfolio/ok.jpg']);
});

it('enforces the ten photo cap inside the transaction', function (): void {
    $profile = CreatesMasters::make();
    SpecialistPortfolioItem::factory()->count(9)->create(['user_id' => $profile->user_id]);

    $disk = Mockery::mock(Filesystem::class);
    $disk->shouldReceive('putFileAs')->never();
    $disk->shouldReceive('delete')->andReturn(true);
    $disk->shouldReceive('url')->andReturn('http://localhost/x.jpg');

    $factory = Mockery::mock(FilesystemFactory::class);
    $factory->shouldReceive('disk')->with('public_media')->andReturn($disk);

    $this->app->instance('filesystem', $factory);

    $this->actingAs($profile->user, 'sanctum')
        ->post('/api/v1/specialist/portfolio', [
            'photos' => [
                UploadedFile::fake()->image('a.jpg'),
                UploadedFile::fake()->image('b.jpg'),
            ],
        ], ['Accept' => 'application/json'])
        ->assertStatus(422)
        ->assertJsonValidationErrors(['photos']);

    // Лимит проверяется ДО записи в бакет — ни одного putFile.
    expect(SpecialistPortfolioItem::query()->count())->toBe(9);
});
