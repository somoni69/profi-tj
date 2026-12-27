<?php

declare(strict_types=1);

use App\Support\Media\PhotoMetadata;

/*
| Метаданные вырезаются, картинка и поворот остаются.
| 'GPS-SECRET' в файлах — метка места, где лежали бы координаты.
*/

function photoBytes(string $format, int $width = 40, int $height = 20): string
{
    $image = imagecreatetruecolor($width, $height);
    imagefilledrectangle($image, 0, 0, intdiv($width, 2), $height, imagecolorallocate($image, 200, 22, 29));

    ob_start();
    match ($format) {
        'jpeg' => imagejpeg($image, null, 90),
        'png' => imagepng($image),
        'webp' => imagewebp($image),
    };

    return (string) ob_get_clean();
}

/** Блок EXIF: поворот и «координаты» после таблицы. */
function exifSegment(int $orientation, bool $littleEndian = false): string
{
    [$order, $short, $long] = $littleEndian ? ['II', 'v', 'V'] : ['MM', 'n', 'N'];

    $body = "Exif\0\0".$order.pack($short, 42).pack($long, 8)
        .pack($short, 1)
        .pack($short, 0x0112).pack($short, 3).pack($long, 1).pack($short, $orientation)."\0\0"
        .pack($long, 0)
        .'GPS-SECRET';

    return "\xFF\xE1".pack('n', strlen($body) + 2).$body;
}

function pngChunk(string $type, string $data): string
{
    return pack('N', strlen($data)).$type.$data.pack('N', crc32($type.$data));
}

it('removes coordinates from a JPEG and keeps the rotation', function (bool $littleEndian): void {
    $jpeg = photoBytes('jpeg');
    $dirty = substr($jpeg, 0, 2).exifSegment(6, $littleEndian).substr($jpeg, 2);

    $clean = (string) PhotoMetadata::clean($dirty);

    expect($clean)->not->toContain('GPS-SECRET')
        // Orientation = 6 в новом коротком блоке.
        ->toContain("\x01\x12\x00\x03\x00\x00\x00\x01\x00\x06")
        ->and(array_slice((array) getimagesizefromstring($clean), 0, 2))->toBe([40, 20]);
})->with(['big endian' => [false], 'little endian' => [true]]);

it('keeps JPEG pixels untouched', function (): void {
    $jpeg = photoBytes('jpeg');
    $clean = (string) PhotoMetadata::clean(substr($jpeg, 0, 2).exifSegment(1).substr($jpeg, 2));

    $before = imagecreatefromstring($jpeg);
    $after = imagecreatefromstring($clean);

    expect($clean)->not->toContain('Exif');

    foreach ([[2, 2], [19, 10], [39, 19]] as [$x, $y]) {
        expect(imagecolorat($after, $x, $y))->toBe(imagecolorat($before, $x, $y));
    }
});

it('drops JPEG comments and anything after the end of the picture', function (): void {
    $jpeg = photoBytes('jpeg');
    $comment = "\xFF\xFE".pack('n', 12).'GPS-SECRET';
    $dirty = substr($jpeg, 0, 2).$comment.substr($jpeg, 2).'ftypmp42 GPS-SECRET';

    $clean = (string) PhotoMetadata::clean($dirty);

    expect($clean)->not->toContain('GPS-SECRET')
        ->toEndWith("\xFF\xD9");
});

it('removes metadata chunks from a PNG', function (): void {
    $png = photoBytes('png');
    // Первый блок после подписи — IHDR: 8 + 25 байт.
    $dirty = substr($png, 0, 33)
        .pngChunk('eXIf', 'GPS-SECRET')
        .pngChunk('iTXt', 'GPS-SECRET')
        .substr($png, 33);

    $clean = (string) PhotoMetadata::clean($dirty);

    expect($clean)->not->toContain('GPS-SECRET')
        ->and(array_slice((array) getimagesizefromstring($clean), 0, 2))->toBe([40, 20]);
});

it('removes metadata chunks from a WebP and clears their flags', function (): void {
    // Контейнер собран вручную: сами данные кадра чистка не разбирает.
    $chunks = 'VP8X'.pack('V', 10).chr(0x08 | 0x04 | 0x10).str_repeat("\0", 9)
        .'VP8 '.pack('V', 3)."abc\0"
        .'EXIF'.pack('V', 10).'GPS-SECRET'
        .'XMP '.pack('V', 10).'GPS-SECRET';
    $dirty = 'RIFF'.pack('V', strlen($chunks) + 4).'WEBP'.$chunks;

    $clean = (string) PhotoMetadata::clean($dirty);

    expect($clean)->not->toContain('GPS-SECRET')
        ->toContain('VP8 '.pack('V', 3)."abc\0")
        ->and(ord($clean[20]))->toBe(0x10)
        ->and(unpack('V', substr($clean, 4, 4))[1])->toBe(strlen($clean) - 8);
});

it('gives up on a broken structure instead of guessing', function (string $bytes): void {
    expect(PhotoMetadata::clean($bytes))->toBeNull();
})->with([
    'не изображение' => ['hello'],
    'JPEG с ложной длиной' => ["\xFF\xD8\xFF\xE1\xFF\xFFabc"],
    'обрезанный PNG' => ["\x89PNG\r\n\x1A\n\x00\x00\x00\x0DIHDR"],
]);
