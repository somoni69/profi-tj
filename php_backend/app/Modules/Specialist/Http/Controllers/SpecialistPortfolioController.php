<?php

declare(strict_types=1);

namespace App\Modules\Specialist\Http\Controllers;

use App\Modules\Specialist\Http\Requests\StorePortfolioRequest;
use App\Modules\Specialist\Models\SpecialistPortfolioItem;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Storage;
use Illuminate\Support\Str;
use Illuminate\Validation\ValidationException;

/**
 * Портфолио мастера: фото работ в бакете public_media.
 */
class SpecialistPortfolioController
{
    private const MAX_ITEMS = 10;

    public function store(StorePortfolioRequest $request): JsonResponse
    {
        $user = $request->user();
        abort_unless($user->is_specialist_activated, 403, 'Доступно только активированному мастеру.');

        $photos = $request->file('photos', []);
        $currentCount = SpecialistPortfolioItem::query()->where('user_id', $user->id)->count();

        if ($currentCount + count($photos) > self::MAX_ITEMS) {
            throw ValidationException::withMessages([
                'photos' => 'В портфолио может быть не более '.self::MAX_ITEMS.' фото.',
            ]);
        }

        $disk = Storage::disk('public_media');
        $created = [];

        foreach ($photos as $index => $photo) {
            $key = $photo->store("portfolio/{$user->id}", 'public_media');

            $item = SpecialistPortfolioItem::query()->create([
                'user_id' => $user->id,
                's3_key' => $key,
                'sort_order' => $currentCount + $index,
            ]);

            $created[] = ['id' => $item->id, 'url' => $disk->url($key)];
        }

        return response()->json(['data' => $created], 201);
    }

    public function destroy(Request $request, string $id): JsonResponse
    {
        // Не-UUID отсекаем до БД (SQLSTATE 22P02 на PostgreSQL → 404).
        abort_unless(Str::isUuid($id), 404);

        $item = SpecialistPortfolioItem::query()->findOrFail($id);

        // Чужое фото — как будто не существует: 404, а не 403 (B-L1).
        abort_unless($item->user_id === $request->user()->id, 404, 'Фото не найдено.');

        Storage::disk('public_media')->delete($item->s3_key);
        $item->delete();

        return response()->json(null, 204);
    }
}
