<?php

declare(strict_types=1);

namespace App\Filament\Support;

use Illuminate\Support\Facades\Storage;
use Illuminate\Support\HtmlString;
use Throwable;

/**
 * Безопасный доступ к KYC-фото из диска private_kyc.
 *
 * Прод (s3/R2): temporaryUrl(+5 min) — требование Указа РТ №23310.
 * local/testing: temporaryUrl бросает исключение → fallback на Storage::url,
 * если и он недоступен — заглушка «фото недоступно в local».
 */
final class KycPhoto
{
    public static function url(?string $key): ?string
    {
        if (blank($key)) {
            return null;
        }

        $disk = Storage::disk('private_kyc');

        if (config('filesystems.disks.private_kyc.driver') === 's3') {
            try {
                return $disk->temporaryUrl($key, now()->addMinutes(5));
            } catch (Throwable) {
                // local/testing fake-диск не умеет подписанные ссылки — fallback ниже.
            }
        }

        try {
            return $disk->url($key);
        } catch (Throwable) {
            return null;
        }
    }

    public static function html(?string $key, string $label): HtmlString
    {
        $url = self::url($key);

        if ($url === null) {
            return new HtmlString(
                '<span class="text-sm text-gray-500 dark:text-gray-400">Фото недоступно в local-окружении</span>'
            );
        }

        return new HtmlString(
            '<a href="'.e($url).'" target="_blank" rel="noopener noreferrer">'
            .'<img src="'.e($url).'" alt="'.e($label).'" loading="lazy" '
            .'style="max-height:280px;max-width:100%;border-radius:0.5rem;border:1px solid rgba(0,0,0,.1)">'
            .'</a>'
        );
    }
}
