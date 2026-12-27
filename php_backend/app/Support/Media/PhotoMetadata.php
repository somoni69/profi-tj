<?php

declare(strict_types=1);

namespace App\Support\Media;

use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Log;

/**
 * Удаляет из фото метаданные: координаты съёмки, модель телефона, время.
 *
 * Фото заказа снимают дома, и GPS в файле — это адрес клиента. Картинка не
 * пережимается: вырезаются только служебные блоки, поэтому качество прежнее,
 * а большое фото не занимает память воркера, как при разборе через GD.
 * Поворот JPEG сохраняется: без него снимки с телефона лягут на бок.
 */
final class PhotoMetadata
{
    private const PNG_SIGNATURE = "\x89PNG\r\n\x1A\n";

    /** Блоки PNG с текстом, датой и EXIF. */
    private const PNG_DROPPED = ['eXIf', 'tEXt', 'zTXt', 'iTXt', 'tIME'];

    /** Блоки WebP с EXIF и XMP и их биты во флагах VP8X. */
    private const WEBP_DROPPED = ['EXIF', 'XMP '];

    private const WEBP_METADATA_FLAGS = 0x08 | 0x04;

    /**
     * Очистить загруженный файл на месте — до store(). Незнакомую структуру
     * не трогаем: файл уже прошёл проверку «это изображение».
     */
    public static function strip(UploadedFile $file): void
    {
        $path = $file->getRealPath();
        $original = $path !== false ? file_get_contents($path) : false;

        if ($path === false || $original === false) {
            return;
        }

        $clean = self::clean($original);

        if ($clean === null) {
            Log::warning('photo.metadata_not_stripped', ['mime' => $file->getMimeType()]);

            return;
        }

        if ($clean !== $original) {
            file_put_contents($path, $clean);
            clearstatcache(true, $path);
        }
    }

    /**
     * Байты без метаданных или null, если структуру разобрать не удалось.
     */
    public static function clean(string $bytes): ?string
    {
        return match (true) {
            str_starts_with($bytes, "\xFF\xD8") => self::cleanJpeg($bytes),
            str_starts_with($bytes, self::PNG_SIGNATURE) => self::cleanPng($bytes),
            str_starts_with($bytes, 'RIFF') && substr($bytes, 8, 4) === 'WEBP' => self::cleanWebp($bytes),
            default => null,
        };
    }

    private static function cleanJpeg(string $bytes): ?string
    {
        $length = strlen($bytes);
        $result = "\xFF\xD8";
        $offset = 2;

        while ($offset < $length) {
            if ($bytes[$offset] !== "\xFF") {
                return null;
            }

            // Перед маркером допустимы байты-заполнители FF.
            $offset += strspn($bytes, "\xFF", $offset);

            if ($offset >= $length) {
                return null;
            }

            $marker = ord($bytes[$offset]);
            $offset++;

            // Конец снимка. Всё, что после него (видео «живого фото», второй
            // кадр), — отдельные файлы со своими координатами: не берём.
            if ($marker === 0xD9) {
                return $result."\xFF\xD9";
            }

            $size = self::uint(substr($bytes, $offset, 2), 'n');

            if ($size === null || $size < 2 || $offset + $size > $length) {
                return null;
            }

            $segment = substr($bytes, $offset, $size);
            $offset += $size;

            if ($marker === 0xE1) {
                $result .= self::orientationSegment(substr($segment, 2));
            } elseif (self::keepsJpegSegment($marker, substr($segment, 2, 11))) {
                $result .= "\xFF".chr($marker).$segment;
            }

            if ($marker !== 0xDA) {
                continue;
            }

            // Сжатые данные тянутся до следующего настоящего маркера: FF00 —
            // это байт FF внутри данных, FFD0–FFD7 — метки перезапуска.
            if (preg_match('/\xFF[^\x00\xD0-\xD7\xFF]/s', $bytes, $match, PREG_OFFSET_CAPTURE, $offset) !== 1) {
                // Конца снимка нет (обрезанный файл): берём остаток как есть.
                return $result.substr($bytes, $offset);
            }

            $next = $match[0][1];
            $result .= substr($bytes, $offset, $next - $offset);
            $offset = $next;
        }

        return $result;
    }

    /**
     * Остаётся то, без чего картинка изменится: таблицы, JFIF, цветовой
     * профиль и признак цветовой схемы Adobe.
     */
    private static function keepsJpegSegment(int $marker, string $head): bool
    {
        $application = $marker >= 0xE0 && $marker <= 0xEF;

        return match (true) {
            $marker === 0xFE => false,
            ! $application, $marker === 0xE0, $marker === 0xEE => true,
            $marker === 0xE2 => $head === 'ICC_PROFILE',
            default => false,
        };
    }

    /**
     * Блок EXIF с одним полем — поворотом. Пусто, если поворота нет.
     */
    private static function orientationSegment(string $payload): string
    {
        $orientation = str_starts_with($payload, "Exif\0\0")
            ? self::orientation(substr($payload, 6))
            : null;

        if ($orientation === null || $orientation < 2 || $orientation > 8) {
            return '';
        }

        $tiff = "MM\x00\x2A\x00\x00\x00\x08"          // порядок байтов, адрес таблицы
            ."\x00\x01"                                // одно поле
            ."\x01\x12\x00\x03\x00\x00\x00\x01"        // Orientation, SHORT, одно значение
            ."\x00".chr($orientation)."\x00\x00"
            ."\x00\x00\x00\x00";                       // следующей таблицы нет

        $body = "Exif\0\0".$tiff;

        return "\xFF\xE1".pack('n', strlen($body) + 2).$body;
    }

    private static function orientation(string $tiff): ?int
    {
        [$short, $long] = match (substr($tiff, 0, 2)) {
            'MM' => ['n', 'N'],
            'II' => ['v', 'V'],
            default => [null, null],
        };

        if ($short === null || $long === null) {
            return null;
        }

        $table = self::uint(substr($tiff, 4, 4), $long);
        $count = $table !== null ? self::uint(substr($tiff, $table, 2), $short) : null;

        if ($table === null || $count === null) {
            return null;
        }

        for ($i = 0; $i < $count; $i++) {
            $entry = substr($tiff, $table + 2 + $i * 12, 12);

            if (strlen($entry) < 12) {
                return null;
            }

            if (self::uint(substr($entry, 0, 2), $short) === 0x0112) {
                return self::uint(substr($entry, 8, 2), $short);
            }
        }

        return null;
    }

    private static function cleanPng(string $bytes): ?string
    {
        $result = self::PNG_SIGNATURE;
        $offset = strlen(self::PNG_SIGNATURE);

        while (true) {
            $size = self::uint(substr($bytes, $offset, 4), 'N');
            $type = substr($bytes, $offset + 4, 4);

            // Длина данных + сама длина, тип и контрольная сумма.
            if ($size === null || strlen($type) < 4 || $offset + $size + 12 > strlen($bytes)) {
                return null;
            }

            if (! in_array($type, self::PNG_DROPPED, true)) {
                $result .= substr($bytes, $offset, $size + 12);
            }

            $offset += $size + 12;

            if ($type === 'IEND') {
                return $result;
            }
        }
    }

    private static function cleanWebp(string $bytes): ?string
    {
        $declared = self::uint(substr($bytes, 4, 4), 'V');

        if ($declared === null) {
            return null;
        }

        $end = min(strlen($bytes), $declared + 8);
        $offset = 12;
        $chunks = '';

        while ($offset + 8 <= $end) {
            $type = substr($bytes, $offset, 4);
            $size = self::uint(substr($bytes, $offset + 4, 4), 'V');

            if ($size === null || $offset + 8 + $size > $end) {
                return null;
            }

            // Блок нечётной длины дополнен одним байтом.
            $chunk = str_pad(substr($bytes, $offset, 8 + $size), 8 + $size + $size % 2, "\0");
            $offset += 8 + $size + $size % 2;

            if (in_array($type, self::WEBP_DROPPED, true)) {
                continue;
            }

            if ($type === 'VP8X' && $size > 0) {
                $chunk[8] = chr(ord($chunk[8]) & ~self::WEBP_METADATA_FLAGS);
            }

            $chunks .= $chunk;
        }

        return 'RIFF'.pack('V', strlen($chunks) + 4).'WEBP'.$chunks;
    }

    /**
     * Беззнаковое целое в формате unpack() или null, если байтов не хватает.
     */
    private static function uint(string $bytes, string $format): ?int
    {
        $needed = in_array($format, ['n', 'v'], true) ? 2 : 4;

        if (strlen($bytes) < $needed) {
            return null;
        }

        $value = unpack($format, $bytes);

        return $value === false ? null : (int) $value[1];
    }
}
