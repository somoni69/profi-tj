<?php

declare(strict_types=1);

use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Storage;
use Illuminate\Support\Str;

/*
| Фото из закрытого бакета: постоянный адрес /media/{ключ} ведёт на
| подписанную ссылку. Диск — настоящий драйвер s3 с тестовыми ключами:
| ссылка подписывается локально, без обращения к сети.
*/

beforeEach(function (): void {
    config([
        'filesystems.disks.public_media.key' => 'media-key',
        'filesystems.disks.public_media.secret' => 'media-secret',
        'filesystems.disks.public_media.bucket' => 'media-test',
        'filesystems.disks.public_media.endpoint' => 'https://storage.example.com',
        'filesystems.disks.public_media.url' => 'http://localhost/media',
    ]);
    Storage::forgetDisk('public_media');
});

afterEach(fn () => Storage::forgetDisk('public_media'));

it('redirects a photo to a signed link that outlives the cache', function (string $folder): void {
    $key = "{$folder}/".Str::uuid7().'/'.Str::random(40).'.jpg';

    $response = $this->get(Storage::disk('public_media')->url($key));

    $response->assertRedirect();
    $location = (string) $response->headers->get('Location');
    expect($location)->toStartWith("https://media-test.storage.example.com/{$key}?")
        ->toContain('X-Amz-Signature=')
        ->toContain('X-Amz-Expires=3600')
        ->not->toContain('media-secret');
    expect($response->headers->get('Cache-Control'))->toContain('max-age=1800');
})->with(['orders', 'portfolio', 'chat']);

it('accepts the file names that uploads produce', function (): void {
    Storage::fake('public_media');
    $key = UploadedFile::fake()->image('фото.png')->store('orders/'.Str::uuid7(), 'public_media');

    $this->get("/media/{$key}")->assertRedirect();
});

it('does not sign anything outside photo folders', function (string $path): void {
    $this->get("/media/{$path}")->assertNotFound();
})->with([
    'passport' => ['kyc/01890a5d-ac96-774b-bcce-b302099a8057/front.jpg'],
    'traversal' => ['orders/../kyc/01890a5d-ac96-774b-bcce-b302099a8057/front.jpg'],
    'other extension' => ['orders/01890a5d-ac96-774b-bcce-b302099a8057/'.str_repeat('a', 40).'.php'],
    'folder listing' => ['orders'],
]);

it('keeps photos and passports in private buckets with separate keys', function (): void {
    $source = (string) file_get_contents(config_path('filesystems.php'));

    expect(config('filesystems.disks.public_media.visibility'))->toBe('private')
        ->and(config('filesystems.disks.private_kyc.visibility'))->toBe('private')
        ->and($source)->toContain("env('MEDIA_ACCESS_KEY_ID')")
        ->and($source)->toContain("env('KYC_ACCESS_KEY_ID')");
});
