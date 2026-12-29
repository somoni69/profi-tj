<?php

declare(strict_types=1);

namespace App\Modules\Specialist\Http\Controllers;

use App\Modules\Auth\Models\User;
use App\Modules\Specialist\Http\Requests\StorePortfolioRequest;
use App\Modules\Specialist\Models\SpecialistPortfolioItem;
use App\Modules\Specialist\Services\SpecialistApprovalService;
use App\Support\Media\PhotoMetadata;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Storage;
use Illuminate\Support\Str;
use Illuminate\Validation\ValidationException;
use Throwable;

/**
 * Портфолио мастера: фото работ в бакете public_media.
 */
class SpecialistPortfolioController
{
    private const MAX_ITEMS = 10;

    public function __construct(private readonly SpecialistApprovalService $approvals) {}

    public function store(StorePortfolioRequest $request): JsonResponse
    {
        $user = $request->user();
        abort_unless($user->is_specialist_activated, 403, 'Доступно только активированному мастеру.');

        $photos = $request->file('photos', []);
        $disk = Storage::disk('public_media');

        // Дешёвая проверка до загрузки: заведомо лишние файлы в бакет не шлём.
        // Точный лимит держит повторный подсчёт под блокировкой ниже.
        $this->assertFits($this->countItems($user->id), count($photos));

        /** @var list<string> $storedKeys */
        $storedKeys = [];

        try {
            // Загрузка — вне транзакции: блокировка строки users на время похода
            // в S3 задерживала бы отклики, ledger и уведомления мастера (их
            // внешний ключ ссылается на эту строку).
            foreach ($photos as $photo) {
                PhotoMetadata::strip($photo);
                $key = $photo->store("portfolio/{$user->id}", 'public_media');

                // store() отдаёт false при ошибке записи (аудит M1):
                // раньше false сохранялся как s3_key.
                if ($key === false) {
                    throw ValidationException::withMessages([
                        'photos' => 'Не удалось сохранить фото. Попробуйте ещё раз.',
                    ]);
                }

                $storedKeys[] = $key;
            }

            $created = DB::transaction(function () use ($user, $disk, $storedKeys): array {
                // Строка мастера — точка сериализации: счётчик и вставка идут
                // под одной блокировкой (аудит M1), а не «посчитали → вставили».
                User::query()->whereKey($user->id)->lockForUpdate()->firstOrFail();

                $currentCount = $this->countItems($user->id);
                $this->assertFits($currentCount, count($storedKeys));

                $created = [];

                foreach ($storedKeys as $index => $key) {
                    $item = SpecialistPortfolioItem::query()->create([
                        'user_id' => $user->id,
                        's3_key' => $key,
                        'sort_order' => $currentCount + $index,
                    ]);

                    $created[] = ['id' => $item->id, 'url' => $disk->url($key)];
                }

                $this->approvals->requeueDeclined($user->id);

                return $created;
            });
        } catch (Throwable $e) {
            // Строк в БД нет: уже записанные объекты удаляем, чтобы в бакете не
            // остались сироты. Сбой удаления не должен подменить причину отказа.
            if ($storedKeys !== []) {
                rescue(fn (): bool => $disk->delete($storedKeys));
            }

            throw $e;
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
        DB::transaction(function () use ($item): void {
            $item->delete();
            $this->approvals->requeueDeclined($item->user_id);
        });

        return response()->json(null, 204);
    }

    private function countItems(string $userId): int
    {
        return SpecialistPortfolioItem::query()->where('user_id', $userId)->count();
    }

    private function assertFits(int $current, int $adding): void
    {
        if ($current + $adding > self::MAX_ITEMS) {
            throw ValidationException::withMessages([
                'photos' => 'В портфолио может быть не более '.self::MAX_ITEMS.' фото.',
            ]);
        }
    }
}
