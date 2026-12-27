<?php

declare(strict_types=1);

namespace App\Http\Controllers\Admin;

use App\Support\Admin\AdminAction;
use App\Support\Admin\AdminTime;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Arr;

/**
 * Чтение журнала действий администраторов.
 *
 * Append-only: здесь только просмотр — записи создаёт AdminActionLog из
 * действий деска и Filament. Доступ — только для роли admin (модератору
 * журнал закрыт, см. middleware EnsurePanelRole в routes/admin.php).
 */
class AdminActionController
{
    /**
     * GET /api/v1/admin/actions — пагинированный журнал (свежие сверху).
     */
    public function index(Request $request): JsonResponse
    {
        // Пустая строка в фильтре — это «фильтр не задан», а не «некорректная
        // дата»: панель шлёт пустые поля формы, 422 здесь был бы ложной ошибкой.
        $request->merge([
            'from' => $this->blankToNull($request->query('from')),
            'to' => $this->blankToNull($request->query('to')),
        ]);

        $filters = $request->validate([
            'action' => ['sometimes', 'nullable', 'string', 'max:64'],
            'actor_id' => ['sometimes', 'nullable', 'string', 'max:64'],
            'target_type' => ['sometimes', 'nullable', 'string', 'max:32'],
            'from' => ['sometimes', 'nullable', 'date'],
            'to' => ['sometimes', 'nullable', 'date'],
            'page' => ['sometimes', 'nullable', 'integer', 'min:1'],
        ]);

        $paginator = AdminAction::query()
            ->when(filled($filters['action'] ?? null), fn ($query) => $query->where('action', $filters['action']))
            ->when(filled($filters['actor_id'] ?? null), fn ($query) => $query->where('actor_id', $filters['actor_id']))
            ->when(filled($filters['target_type'] ?? null), fn ($query) => $query->where('target_type', $filters['target_type']))
            ->when(filled($filters['from'] ?? null), fn ($query) => $query->where('created_at', '>=', AdminTime::bound($filters['from'])))
            ->when(filled($filters['to'] ?? null), fn ($query) => $query->where('created_at', '<=', AdminTime::bound($filters['to'], endOfDay: true)))
            ->orderByDesc('created_at')
            ->orderByDesc('id')
            ->paginate(20)
            ->withQueryString();

        $items = $paginator->getCollection()
            ->map(fn (AdminAction $row): array => [
                'id' => $row->id,
                'actor_id' => $row->actor_id,
                'actor_name' => $row->actor_name,
                'action' => $row->action,
                'target_type' => $row->target_type,
                'target_id' => $row->target_id,
                'meta' => $row->meta,
                'created_at' => AdminTime::iso($row->created_at),
            ])
            ->all();

        // Формат пагинации Laravel: {data, links, meta}. Сам пагинатор
        // сериализуется плоско, поэтому собираем обёртку вручную — так же,
        // как это делает PaginatedResourceResponse.
        $paginated = $paginator->toArray();

        return response()->json([
            'data' => $items,
            'links' => [
                'first' => $paginated['first_page_url'] ?? null,
                'last' => $paginated['last_page_url'] ?? null,
                'prev' => $paginated['prev_page_url'] ?? null,
                'next' => $paginated['next_page_url'] ?? null,
            ],
            'meta' => Arr::except($paginated, [
                'data',
                'first_page_url',
                'last_page_url',
                'prev_page_url',
                'next_page_url',
            ]),
        ]);
    }

    private function blankToNull(mixed $value): mixed
    {
        return is_string($value) && trim($value) === '' ? null : $value;
    }
}
