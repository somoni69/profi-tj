<?php

declare(strict_types=1);

use App\Modules\Specialist\Models\SpecialistPortfolioItem;
use Illuminate\Contracts\Filesystem\Factory as FilesystemFactory;
use Illuminate\Contracts\Filesystem\Filesystem;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\DB;
use Tests\Feature\Specialist\Support\CreatesMasters;

/*
| Файлы уходят в S3 до транзакции: блокировка строки users на время загрузки
| останавливала бы отклики, ledger и уведомления мастера.
*/

it('uploads photos outside the database transaction', function (): void {
    $profile = CreatesMasters::make();
    $outerLevel = DB::transactionLevel();
    $uploadLevel = null;

    $disk = Mockery::mock(Filesystem::class);
    $disk->shouldReceive('putFileAs')->once()->andReturnUsing(function () use (&$uploadLevel): string {
        $uploadLevel = DB::transactionLevel();

        return 'portfolio/new.jpg';
    });
    $disk->shouldReceive('url')->andReturn('http://localhost/new.jpg');

    $factory = Mockery::mock(FilesystemFactory::class);
    $factory->shouldReceive('disk')->with('public_media')->andReturn($disk);
    $this->app->instance('filesystem', $factory);

    $this->actingAs($profile->user, 'sanctum')
        ->post('/api/v1/specialist/portfolio', [
            'photos' => [UploadedFile::fake()->image('a.jpg')],
        ], ['Accept' => 'application/json'])
        ->assertCreated()
        ->assertJsonPath('data.0.url', 'http://localhost/new.jpg');

    expect($uploadLevel)->toBe($outerLevel)
        ->and(SpecialistPortfolioItem::query()->value('s3_key'))->toBe('portfolio/new.jpg');
});

it('keeps the limit and removes files when a parallel upload took the last places', function (): void {
    $profile = CreatesMasters::make();
    $deleted = [];

    $disk = Mockery::mock(Filesystem::class);
    $disk->shouldReceive('putFileAs')->once()->andReturnUsing(function () use ($profile): string {
        // Параллельный запрос заполнил портфолио, пока грузился этот файл.
        SpecialistPortfolioItem::factory()->count(10)->create(['user_id' => $profile->user_id]);

        return 'portfolio/late.jpg';
    });
    $disk->shouldReceive('url')->andReturn('http://localhost/late.jpg');
    $disk->shouldReceive('delete')->once()->andReturnUsing(function (array $keys) use (&$deleted): bool {
        $deleted = $keys;

        return true;
    });

    $factory = Mockery::mock(FilesystemFactory::class);
    $factory->shouldReceive('disk')->with('public_media')->andReturn($disk);
    $this->app->instance('filesystem', $factory);

    $this->actingAs($profile->user, 'sanctum')
        ->post('/api/v1/specialist/portfolio', [
            'photos' => [UploadedFile::fake()->image('a.jpg')],
        ], ['Accept' => 'application/json'])
        ->assertStatus(422)
        ->assertJsonValidationErrors(['photos']);

    expect(SpecialistPortfolioItem::query()->count())->toBe(10)
        ->and($deleted)->toBe(['portfolio/late.jpg']);
});
