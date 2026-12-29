<?php

declare(strict_types=1);

namespace App\Modules\Specialist\Http\Controllers;

use App\Modules\Specialist\Http\Requests\StoreSpecialistServiceRequest;
use App\Modules\Specialist\Http\Resources\SpecialistServiceResource;
use App\Modules\Specialist\Models\SpecialistService;
use App\Modules\Specialist\Services\SpecialistApprovalService;
use App\Support\Database\Savepoint;
use Illuminate\Database\UniqueConstraintViolationException;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;
use Illuminate\Validation\ValidationException;

/**
 * Прайс-лист мастера: услуги по категориям (UNIQUE user+category).
 */
class SpecialistServiceController
{
    public function __construct(private readonly SpecialistApprovalService $approvals) {}

    public function store(StoreSpecialistServiceRequest $request): JsonResponse
    {
        $user = $request->user();
        abort_unless($user->is_specialist_activated, 403, 'Доступно только активированному мастеру.');

        $data = $request->validated();

        $exists = SpecialistService::query()
            ->where('user_id', $user->id)
            ->where('category_id', $data['category_id'])
            ->exists();

        if ($exists) {
            throw ValidationException::withMessages([
                'category_id' => 'Услуга в этой категории уже добавлена.',
            ]);
        }

        try {
            // Savepoint: конфликт уникальности не должен прерывать внешнюю
            // транзакцию (на PostgreSQL ошибка abort'ит её — catch ниже получил бы
            // 25P02 вместо исходной ошибки).
            $service = Savepoint::run(function () use ($user, $data): SpecialistService {
                $service = SpecialistService::query()->create([
                    'user_id' => $user->id,
                    'category_id' => $data['category_id'],
                    'price_from_tjs' => $data['price_from_tjs'],
                    'price_unit' => $data['price_unit'],
                    'comment' => $data['comment'] ?? null,
                ]);
                $this->approvals->requeueDeclined($user->id);

                return $service;
            });
        } catch (UniqueConstraintViolationException) {
            // Гонка: параллельный запрос успел добавить услугу в эту категорию.
            throw ValidationException::withMessages([
                'category_id' => 'Услуга в этой категории уже добавлена.',
            ]);
        }

        return (new SpecialistServiceResource($service))->response()->setStatusCode(201);
    }

    public function destroy(Request $request, string $id): JsonResponse
    {
        // Не-UUID отсекаем до БД (SQLSTATE 22P02 на PostgreSQL → 404).
        abort_unless(Str::isUuid($id), 404);

        $service = SpecialistService::query()->findOrFail($id);

        // Чужая услуга — как будто не существует: 404, а не 403 (B-L1).
        // 403 подтверждал бы по UUID, что объект существует.
        abort_unless($service->user_id === $request->user()->id, 404, 'Услуга не найдена.');

        DB::transaction(function () use ($service): void {
            $service->delete();
            $this->approvals->requeueDeclined($service->user_id);
        });

        return response()->json(null, 204);
    }
}
