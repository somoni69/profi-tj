<?php

declare(strict_types=1);

namespace App\Http\Controllers\Admin;

use App\Modules\Auth\Models\User;
use App\Modules\Orders\Models\Order;
use Illuminate\Contracts\Pagination\LengthAwarePaginator;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

/**
 * Поиск по всей базе с постраничным выводом. Деск отдаёт только последние
 * 50 строк, поэтому старого пользователя или заказ иначе не найти.
 */
class AdminSearchController
{
    private const PER_PAGE = 50;

    /**
     * GET /api/v1/admin/users — только admin.
     */
    public function users(Request $request): JsonResponse
    {
        $term = $this->term($request);

        $page = User::query()
            ->with(['city', 'specialistProfile'])
            ->when($term !== null, function (Builder $query) use ($term): void {
                $query->where(function (Builder $match) use ($term): void {
                    $like = $this->like($term);
                    $phone = $this->phoneLike($term);

                    $match->whereLike('name', $like, caseSensitive: false)
                        ->orWhereHas('city', fn (Builder $city) => $city->whereLike('name_ru', $like, caseSensitive: false));

                    if ($phone !== null) {
                        $match->orWhere('phone', 'like', $phone);
                    }
                });
            })
            ->latest()
            ->orderByDesc('id')
            ->paginate(self::PER_PAGE);

        return $this->respond($page, fn (User $user): array => AdminDeskController::userRow($user));
    }

    /**
     * GET /api/v1/admin/orders — admin и moderator. Поиск по телефону
     * клиента только у admin: иначе модератор мог бы подобрать номер.
     */
    public function orders(Request $request): JsonResponse
    {
        $term = $this->term($request);
        $byPhone = $request->user()->isAdmin();

        $page = Order::query()
            ->with(['client', 'category', 'city'])
            ->when($term !== null, function (Builder $query) use ($term, $byPhone): void {
                $query->where(function (Builder $match) use ($term, $byPhone): void {
                    $like = $this->like($term);
                    $phone = $byPhone ? $this->phoneLike($term) : null;

                    $match->whereLike('title', $like, caseSensitive: false)
                        ->orWhereHas('client', fn (Builder $client) => $client->whereLike('name', $like, caseSensitive: false))
                        ->orWhereHas('category', fn (Builder $category) => $category->whereLike('name_ru', $like, caseSensitive: false))
                        ->orWhereHas('city', fn (Builder $city) => $city->whereLike('name_ru', $like, caseSensitive: false));

                    if ($phone !== null) {
                        $match->orWhereHas('client', fn (Builder $client) => $client->where('phone', 'like', $phone));
                    }
                });
            })
            ->latest()
            ->orderByDesc('id')
            ->paginate(self::PER_PAGE);

        return $this->respond($page, fn (Order $order): array => AdminDeskController::orderRow($order));
    }

    private function term(Request $request): ?string
    {
        $data = $request->validate([
            'q' => ['sometimes', 'nullable', 'string', 'max:100'],
            'page' => ['sometimes', 'nullable', 'integer', 'min:1'],
        ]);

        $term = trim((string) ($data['q'] ?? ''));

        return $term === '' ? null : $term;
    }

    private function like(string $term): string
    {
        return '%'.addcslashes($term, '%_\\').'%';
    }

    /**
     * «+992 90 123-45-67» ищем по цифрам: в базе номер без пробелов.
     */
    private function phoneLike(string $term): ?string
    {
        if (preg_match('/^[\d\s()+-]+$/', $term) !== 1) {
            return null;
        }

        $digits = (string) preg_replace('/\D/', '', $term);

        return strlen($digits) >= 3 ? '%'.$digits.'%' : null;
    }

    private function respond(LengthAwarePaginator $page, callable $row): JsonResponse
    {
        return response()->json([
            'data' => array_map($row, $page->items()),
            'meta' => [
                'current_page' => $page->currentPage(),
                'last_page' => $page->lastPage(),
                'per_page' => $page->perPage(),
                'total' => $page->total(),
            ],
        ]);
    }
}
