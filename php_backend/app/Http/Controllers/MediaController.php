<?php

declare(strict_types=1);

namespace App\Http\Controllers;

use Illuminate\Http\RedirectResponse;
use Illuminate\Support\Facades\Storage;

/**
 * Фото заказов, портфолио и чата: постоянный адрес для закрытого бакета.
 *
 * Перенаправляет на подписанную ссылку, поэтому файл идёт клиенту напрямую
 * из хранилища, минуя воркеры Octane. Адрес, как и раньше, знает только тот,
 * кому API отдал ключ: в имени файла 40 случайных символов.
 *
 * Паспортов здесь нет: диск другой (private_kyc), с отдельными ключами.
 */
class MediaController extends Controller
{
    /** Только папки с фото и только имена, которые даёт UploadedFile::store(). */
    public const KEY_PATTERN = '(orders|portfolio|chat)/[0-9a-f-]{36}/[A-Za-z0-9]{40}\.(jpg|jpeg|png|webp)';

    private const LINK_TTL_MINUTES = 60;

    /** Кэш короче жизни ссылки: клиент не должен получить уже истёкшую. */
    private const CACHE_SECONDS = 1800;

    public function __invoke(string $key): RedirectResponse
    {
        $url = Storage::disk('public_media')->temporaryUrl($key, now()->addMinutes(self::LINK_TTL_MINUTES));

        return redirect()->away($url)
            ->header('Cache-Control', 'public, max-age='.self::CACHE_SECONDS);
    }
}
