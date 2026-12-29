<?php

declare(strict_types=1);

namespace App\Http\Controllers\Admin;

use App\Modules\Auth\Models\User;
use App\Modules\Billing\Models\Purchase;
use App\Modules\Catalog\Models\Category;
use App\Modules\Catalog\Models\City;
use App\Modules\Orders\Models\ClientRequest;
use App\Modules\Orders\Models\Order;
use App\Modules\Reviews\Models\Report;
use App\Modules\Reviews\Models\Review;
use App\Modules\Specialist\Models\MasterLead;
use App\Modules\Specialist\Models\SpecialistProfile;
use Illuminate\Contracts\Pagination\LengthAwarePaginator;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Str;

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
            ->when($this->isId($term), fn (Builder $query) => $query->whereKey($term))
            ->when($term !== null && ! $this->isId($term), function (Builder $query) use ($term): void {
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
            ->when($this->isId($term), fn (Builder $query) => $query->whereKey($term))
            ->when($term !== null && ! $this->isId($term), function (Builder $query) use ($term, $byPhone): void {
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

    /**
     * GET /api/v1/admin/verifications — только admin. Ищем по имени, телефону,
     * Instagram и Telegram.
     */
    public function verifications(Request $request): JsonResponse
    {
        $query = AdminDeskController::verificationQuery();
        $term = $this->term($request);

        if ($term !== null) {
            $handle = $this->like(ltrim($term, '@'));

            $query->where(fn (Builder $match) => $match
                ->whereLike('instagram_username', $handle, caseSensitive: false)
                ->orWhereLike('telegram_username', $handle, caseSensitive: false)
                ->orWhereHas('user', fn (Builder $user) => $this->matchPerson($user, $term)));
        }

        return $this->respond(
            $query->paginate(self::PER_PAGE),
            fn (SpecialistProfile $row): array => AdminDeskController::verificationRow($row),
        );
    }

    /**
     * GET /api/v1/admin/reports — admin и moderator. Ищем по тому, что
     * модератор и так видит в строке: комментарий и объект жалобы.
     */
    public function reports(Request $request): JsonResponse
    {
        $query = Report::query()->with('reportable');
        $term = $this->term($request);

        if ($term !== null) {
            $like = $this->like($term);
            $column = [User::class => 'name', Order::class => 'title', Review::class => 'comment'];

            $query->where(fn (Builder $match) => $match
                ->whereLike('comment', $like, caseSensitive: false)
                ->orWhereHasMorph('reportable', array_keys($column), fn (Builder $target, string $type) => $target
                    ->whereLike($column[$type], $like, caseSensitive: false)));
        }

        return $this->respond(
            AdminDeskController::waitingFirst($query, 'pending')->paginate(self::PER_PAGE),
            fn (Report $row): array => AdminDeskController::reportRow($row),
        );
    }

    /**
     * GET /api/v1/admin/leads — только admin.
     */
    public function leads(Request $request): JsonResponse
    {
        $query = MasterLead::query();
        $term = $this->term($request);

        if ($term !== null) {
            $query->where(function (Builder $match) use ($term): void {
                $this->matchPerson($match, $term);
                $this->orMatchPlace($match, $term);
            });
        }

        return $this->respond(
            AdminDeskController::waitingFirst($query, 'new')->paginate(self::PER_PAGE),
            fn (MasterLead $row): array => AdminDeskController::leadRow($row),
        );
    }

    /**
     * GET /api/v1/admin/requests — только admin.
     */
    public function requests(Request $request): JsonResponse
    {
        $query = ClientRequest::query();
        $term = $this->term($request);

        if ($term !== null) {
            $query->where(function (Builder $match) use ($term): void {
                $this->matchPerson($match, $term, 'description');
                $this->orMatchPlace($match, $term);
            });
        }

        $page = AdminDeskController::waitingFirst($query, 'new')->paginate(self::PER_PAGE);

        return $this->respondRows($page, AdminDeskController::requestRows($page->getCollection()));
    }

    /**
     * GET /api/v1/admin/masters — admin и moderator. По телефону ищет и видит
     * его только admin.
     */
    public function masters(Request $request): JsonResponse
    {
        $query = AdminDeskController::masterQuery();
        $term = $this->term($request);
        $admin = $request->user()->isAdmin();

        if ($this->isId($term)) {
            $query->whereKey($term);
        } elseif ($term !== null) {
            $query->whereHas('user', fn (Builder $user) => $admin
                ? $this->matchPerson($user, $term)
                : $user->whereLike('name', $this->like($term), caseSensitive: false));
        }

        $page = $query->paginate(self::PER_PAGE);

        return $this->respondRows($page, AdminDeskController::masterRows($page->getCollection(), $admin));
    }

    /**
     * GET /api/v1/admin/purchases — только admin.
     */
    public function purchases(Request $request): JsonResponse
    {
        $query = Purchase::query()->with(['user', 'specialist']);
        $term = $this->term($request);

        if ($term !== null) {
            $query->where(fn (Builder $match) => $match
                ->whereLike('comment', $this->like($term), caseSensitive: false)
                ->orWhereHas('user', fn (Builder $user) => $this->matchPerson($user, $term)));
        }

        return $this->respond(
            AdminDeskController::waitingFirst($query, 'pending')->paginate(self::PER_PAGE),
            fn (Purchase $row): array => AdminDeskController::purchaseRow($row),
        );
    }

    /**
     * Имя (или другое текстовое поле) либо телефон. Скобки обязательны: внутри
     * whereHas голый OR обошёл бы связь с внешним запросом.
     */
    private function matchPerson(Builder $query, string $term, string $column = 'name'): void
    {
        $query->where(function (Builder $match) use ($term, $column): void {
            $match->whereLike($column, $this->like($term), caseSensitive: false);

            $phone = $this->phoneLike($term);

            if ($phone !== null) {
                $match->orWhere('phone', 'like', $phone);
            }
        });
    }

    /**
     * Заявки с сайта хранят slug, а оператор ищет по названию.
     */
    private function orMatchPlace(Builder $query, string $term): void
    {
        $like = $this->like($term);

        $query
            ->orWhereIn('city_slug', City::query()->whereLike('name_ru', $like, caseSensitive: false)->select('slug'))
            ->orWhereIn('category_slug', Category::query()->whereLike('name_ru', $like, caseSensitive: false)->select('slug'));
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

    /**
     * Полный id вместо текста: по нему панель открывает запись из жалобы.
     */
    private function isId(?string $term): bool
    {
        return $term !== null && Str::isUuid($term);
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
        return $this->respondRows($page, array_map($row, $page->items()));
    }

    /**
     * @param  list<array<string, mixed>>  $rows
     */
    private function respondRows(LengthAwarePaginator $page, array $rows): JsonResponse
    {
        return response()->json([
            'data' => $rows,
            'meta' => [
                'current_page' => $page->currentPage(),
                'last_page' => $page->lastPage(),
                'per_page' => $page->perPage(),
                'total' => $page->total(),
            ],
        ]);
    }
}
