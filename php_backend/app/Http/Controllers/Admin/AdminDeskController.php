<?php

declare(strict_types=1);

namespace App\Http\Controllers\Admin;

use App\Enums\OrderStatus;
use App\Enums\PurchaseKind;
use App\Enums\PurchaseStatus;
use App\Enums\ReportStatus;
use App\Enums\UserStatus;
use App\Modules\Auth\Models\User;
use App\Modules\Billing\Models\Purchase;
use App\Modules\Billing\Services\PurchaseService;
use App\Modules\Catalog\Models\Category;
use App\Modules\Catalog\Models\City;
use App\Modules\Orders\Models\ClientRequest;
use App\Modules\Orders\Models\Order;
use App\Modules\Orders\Services\OrderService;
use App\Modules\Reviews\Models\Report;
use App\Modules\Reviews\Models\Review;
use App\Modules\Reviews\Services\ReviewService;
use App\Modules\Specialist\Models\MasterLead;
use App\Modules\Specialist\Models\SpecialistPortfolioItem;
use App\Modules\Specialist\Models\SpecialistProfile;
use App\Modules\Specialist\Models\SpecialistService;
use App\Modules\Specialist\Services\SpecialistApprovalService;
use App\Modules\Specialist\Services\SpecialistSocialsService;
use App\Support\Admin\AdminActionLog;
use App\Support\Admin\AdminTime;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Collection;
use Illuminate\Support\Facades\Auth;
use Illuminate\Support\Facades\Storage;
use Illuminate\Support\Str;
use Illuminate\Validation\ValidationException;

class AdminDeskController
{
    /**
     * Общее число строк каждой коллекции деска (без limit выборки).
     * Заполняется методами коллекций из clone базового запроса до limit.
     *
     * @var array<string, int>
     */
    private array $totals = [];

    public function __construct(
        private readonly OrderService $orders,
        private readonly AdminActionLog $actions,
        private readonly SpecialistSocialsService $socials,
    ) {}

    public function show(Request $request): JsonResponse
    {
        $admin = $request->user()->isAdmin();
        [$todayStart, $todayEnd] = AdminTime::today();

        // Модератору админ-коллекции не отдаём — их totals не светим (0),
        // как paidToday в stats ниже.
        $this->totals = [
            'users' => 0,
            'categories' => 0,
            'orders' => 0,
            'verifications' => 0,
            'reports' => 0,
            'leads' => 0,
            'requests' => 0,
            'masters' => 0,
            'purchases' => 0,
        ];

        return response()->json([
            'data' => [
                'role' => $admin ? 'admin' : 'moderator',
                'stats' => [
                    'ordersToday' => Order::query()
                        ->where('created_at', '>=', $todayStart)
                        ->where('created_at', '<', $todayEnd)
                        ->count(),
                    'paidToday' => $admin
                        ? number_format((float) Purchase::query()
                            ->where('status', PurchaseStatus::Paid)
                            ->where('decided_at', '>=', $todayStart)
                            ->where('decided_at', '<', $todayEnd)
                            ->sum('amount_tjs'), 2, '.', '')
                        : '0.00',
                    'openReports' => Report::query()->where('status', ReportStatus::Pending)->count(),
                ],
                'users' => $admin ? $this->users() : [],
                'categories' => $admin ? $this->categories() : [],
                'orders' => $this->orders(),
                'verifications' => $admin ? $this->verifications() : [],
                'reports' => $this->reports(),
                'leads' => $admin ? $this->leads() : [],
                'requests' => $admin ? $this->clientRequests() : [],
                'masters' => $this->masters($admin),
                'purchases' => $admin ? $this->purchases() : [],
                'totals' => $this->totals,
            ],
        ]);
    }

    /**
     * Строка пользователя: одинаковая в деске и в поиске.
     *
     * @return array<string, mixed>
     */
    public static function userRow(User $user): array
    {
        return [
            'id' => $user->id,
            'name' => $user->name ?? '',
            'phone' => $user->phone ?? '',
            'role' => $user->active_role?->value ?? 'client',
            'status' => $user->status?->value ?? 'active',
            'city' => $user->city?->name_ru ?? '',
            'verified' => (bool) $user->specialistProfile?->is_verified_passport,
            'isAdmin' => $user->isAdmin(),
            'panel' => $user->role?->canAccessPanel() === true,
        ];
    }

    /**
     * Строка заказа без телефона и адреса клиента.
     *
     * @return array<string, mixed>
     */
    public static function orderRow(Order $order): array
    {
        return [
            'id' => $order->id,
            'title' => $order->title,
            'clientName' => $order->client?->name ?? 'Удалённый аккаунт',
            'category' => $order->category?->name_ru ?? '',
            'city' => $order->city?->name_ru ?? '',
            'status' => $order->status->value,
            'budget' => $order->budget_tjs !== null ? number_format((float) $order->budget_tjs, 2, '.', '') : null,
            'createdOn' => AdminTime::date($order->created_at) ?? '',
        ];
    }

    /**
     * Мастера с Instagram или Telegram, свежие сверху. За ними — с бейджем,
     * полученным раньше по паспорту: иначе отозвать его неоткуда.
     *
     * @return Builder<SpecialistProfile>
     */
    public static function verificationQuery(): Builder
    {
        return SpecialistProfile::query()
            ->with('user')
            ->whereHas('user')
            ->where(fn (Builder $handles) => $handles
                ->whereNotNull('instagram_username')
                ->orWhereNotNull('telegram_username')
                ->orWhere('is_verified_passport', true))
            // PostgreSQL при DESC ставит NULL первыми, SQLite — последними.
            ->orderByRaw('CASE WHEN socials_added_at IS NULL THEN 1 ELSE 0 END')
            ->orderByDesc('socials_added_at')
            ->orderByDesc('user_id');
    }

    /**
     * @return array<string, mixed>
     */
    public static function verificationRow(SpecialistProfile $row): array
    {
        return [
            'id' => $row->user_id,
            'userName' => $row->user?->name ?? '',
            'phone' => $row->user?->phone ?? '',
            'instagram' => $row->instagram_username,
            'telegram' => $row->telegram_username,
            'status' => $row->badge_revoked_at === null ? 'approved' : 'rejected',
            'submittedOn' => AdminTime::date($row->socials_added_at) ?? '',
            'reason' => $row->badge_revoked_reason,
        ];
    }

    /**
     * @return array<string, mixed>
     */
    public static function reportRow(Report $report): array
    {
        $target = $report->reportable;

        return [
            'id' => $report->id,
            'target' => match (true) {
                $target instanceof User => $target->name ?: 'Пользователь',
                $target instanceof Order => $target->title,
                $target instanceof Review => 'Отзыв: '.(filled($target->comment)
                    ? Str::limit($target->comment, 200)
                    : "без текста, оценка {$target->rating}"),
                default => $target !== null ? 'Объект' : 'Объект удалён',
            },
            'targetType' => $report->reportable_type,
            'targetId' => $report->reportable_id,
            // О ком жалоба: сам человек, клиент заказа или автор отзыва.
            'targetUserId' => match (true) {
                $target instanceof User => $target->id,
                $target instanceof Order, $target instanceof Review => $target->client_id,
                default => null,
            },
            // Кнопка «Скрыть отзыв»: жалоба на отзыв, который ещё виден.
            'canHideReview' => $target instanceof Review && $target->hidden_at === null,
            'reason' => $report->reason->value,
            'status' => $report->status->value,
            'comment' => $report->comment ?? '',
            'createdOn' => AdminTime::date($report->created_at) ?? '',
        ];
    }

    /**
     * @return array<string, mixed>
     */
    public static function leadRow(MasterLead $lead): array
    {
        return [
            'id' => $lead->id,
            'name' => $lead->name,
            'phone' => $lead->phone,
            'city' => $lead->city_slug,
            'category' => $lead->category_slug,
            'status' => $lead->status,
            'createdOn' => AdminTime::date($lead->created_at) ?? '',
        ];
    }

    /**
     * Сразу все строки: названия городов и категорий берутся одним запросом.
     *
     * @param  Collection<int, ClientRequest>  $rows
     * @return list<array<string, mixed>>
     */
    public static function requestRows(Collection $rows): array
    {
        $categories = Category::query()->whereIn('slug', $rows->pluck('category_slug'))->pluck('name_ru', 'slug');
        $cities = City::query()->whereIn('slug', $rows->pluck('city_slug'))->pluck('name_ru', 'slug');

        return $rows
            ->map(fn (ClientRequest $row): array => [
                'id' => $row->id,
                'phone' => $row->phone,
                'description' => $row->description,
                'city' => $cities[$row->city_slug] ?? $row->city_slug,
                'category' => $categories[$row->category_slug] ?? $row->category_slug,
                'status' => $row->status,
                'createdOn' => AdminTime::date($row->created_at) ?? '',
            ])
            ->values()
            ->all();
    }

    /**
     * Анкеты мастеров: ждущие решения первыми.
     *
     * @return Builder<SpecialistProfile>
     */
    public static function masterQuery(): Builder
    {
        return SpecialistProfile::query()
            ->with('user.city')
            ->whereHas('user', fn (Builder $user) => $user->where('is_specialist_activated', true))
            ->orderByRaw('CASE WHEN approved_at IS NULL AND declined_at IS NULL THEN 0 ELSE 1 END')
            ->latest()
            ->orderByDesc('user_id');
    }

    /**
     * Сразу все строки: услуги и портфолио берутся одним запросом на всех.
     * Телефон — только админу.
     *
     * @param  Collection<int, SpecialistProfile>  $rows
     * @return list<array<string, mixed>>
     */
    public static function masterRows(Collection $rows, bool $admin): array
    {
        $services = SpecialistService::query()
            ->with('category')
            ->whereIn('user_id', $rows->pluck('user_id'))
            ->orderBy('created_at')
            ->get()
            ->groupBy('user_id');
        $portfolio = SpecialistPortfolioItem::query()
            ->whereIn('user_id', $rows->pluck('user_id'))
            ->orderBy('sort_order')
            ->get()
            ->groupBy('user_id');
        $disk = Storage::disk('public_media');

        return $rows
            ->map(fn (SpecialistProfile $row): array => [
                'id' => $row->user_id,
                'name' => $row->user?->name ?? '',
                'phone' => $admin ? ($row->user?->phone ?? '') : '',
                'avatarUrl' => $row->user?->avatar_url,
                'city' => $row->user?->city?->name_ru ?? '',
                'services' => $services->get($row->user_id, collect())
                    ->map(fn (SpecialistService $service): string => $service->category?->name_ru ?? '')
                    ->filter()
                    ->values()
                    ->all(),
                'prices' => $services->get($row->user_id, collect())
                    ->map(fn (SpecialistService $service): array => [
                        'service' => $service->category?->name_ru ?? '',
                        'from' => $service->price_from_tjs,
                        'unit' => $service->price_unit?->value,
                    ])
                    ->values()
                    ->all(),
                'portfolio' => $portfolio->get($row->user_id, collect())
                    ->take(10)
                    ->map(fn (SpecialistPortfolioItem $item): array => [
                        'id' => $item->id,
                        'url' => $disk->url($item->s3_key),
                    ])
                    ->values()
                    ->all(),
                'experienceYears' => (int) $row->experience_years,
                'bio' => $row->bio ?? '',
                'status' => $row->approvalStatus(),
                'reason' => $row->decline_reason,
                'createdOn' => AdminTime::date($row->created_at) ?? '',
            ])
            ->values()
            ->all();
    }

    /**
     * @return array<string, mixed>
     */
    public static function purchaseRow(Purchase $row): array
    {
        return [
            'id' => $row->id,
            'userName' => $row->user?->name ?? 'Удалённый аккаунт',
            'phone' => $row->user?->phone ?? '',
            'kind' => $row->kind->value,
            'planCode' => $row->plan_code,
            'specialistName' => $row->specialist?->name,
            'amount' => $row->amount_tjs,
            'responses' => $row->responses,
            'periodDays' => $row->period_days,
            'comment' => $row->comment ?? '',
            'status' => $row->status->value,
            'reason' => $row->reject_reason,
            'createdOn' => AdminTime::date($row->created_at) ?? '',
        ];
    }

    /**
     * Ждущие решения — первыми: иначе старая заявка выпадает за limit деска.
     * Порядок общий с поиском: его вторая страница продолжает деск.
     *
     * @template TModel of Model
     *
     * @param  Builder<TModel>  $query
     * @return Builder<TModel>
     */
    public static function waitingFirst(Builder $query, string $waitingStatus): Builder
    {
        return $query
            ->orderByRaw('CASE WHEN status = ? THEN 0 ELSE 1 END', [$waitingStatus])
            ->latest()
            ->orderByDesc('id');
    }

    public function block(Request $request, User $user): JsonResponse
    {
        $this->guardMutableUser($user);
        if ($user->status !== UserStatus::Active) {
            throw ValidationException::withMessages(['user' => 'Пользователь уже не активен.']);
        }

        $user->update(['status' => UserStatus::Blocked]);
        $user->tokens()->delete();

        $this->actions->record($this->actor($request), 'user.block', 'user', $user->id, [
            'from' => UserStatus::Active->value,
            'to' => UserStatus::Blocked->value,
        ]);

        return response()->json(['data' => ['ok' => true]]);
    }

    public function unblock(Request $request, User $user): JsonResponse
    {
        $this->guardMutableUser($user);
        if ($user->status !== UserStatus::Blocked) {
            throw ValidationException::withMessages(['user' => 'Пользователь не заблокирован.']);
        }

        $user->update(['status' => UserStatus::Active]);

        $this->actions->record($this->actor($request), 'user.unblock', 'user', $user->id, [
            'from' => UserStatus::Blocked->value,
            'to' => UserStatus::Active->value,
        ]);

        return response()->json(['data' => ['ok' => true]]);
    }

    public function toggleCategory(Request $request, Category $category): JsonResponse
    {
        $data = $request->validate(['active' => ['required', 'boolean']]);
        $category->update(['is_active' => $data['active']]);

        $this->actions->record($this->actor($request), 'category.toggle', 'category', $category->id, [
            'active' => (bool) $data['active'],
        ]);

        return response()->json(['data' => ['ok' => true]]);
    }

    public function cancelOrder(Request $request, Order $order): JsonResponse
    {
        $this->orders->cancelByAdmin($order);

        $this->actions->record($this->actor($request), 'order.cancel', 'order', $order->id, [
            'status' => OrderStatus::Cancelled->value,
        ]);

        return response()->json(['data' => ['ok' => true]]);
    }

    /**
     * Вернуть отозванный бейдж «Проверено».
     */
    public function approveKyc(Request $request, User $user): JsonResponse
    {
        if (! $this->socials->restore($user->id)) {
            throw ValidationException::withMessages(['verification' => 'Бейдж не отозван или мастер убрал Instagram и Telegram.']);
        }

        $this->actions->record($this->actor($request), 'kyc.approve', 'verification', $user->id);

        return response()->json(['data' => ['ok' => true]]);
    }

    /**
     * Отозвать бейдж «Проверено».
     */
    public function rejectKyc(Request $request, User $user): JsonResponse
    {
        $data = $request->validate(['reason' => ['required', 'string', 'max:500']]);
        if (! $this->socials->revoke($user->id, $data['reason'])) {
            throw ValidationException::withMessages(['verification' => 'У мастера нет бейджа «Проверено».']);
        }

        $this->actions->record($this->actor($request), 'kyc.revoke', 'verification', $user->id, [
            'reason' => $data['reason'],
        ]);

        return response()->json(['data' => ['ok' => true]]);
    }

    public function approveMaster(Request $request, User $user, SpecialistApprovalService $approvals): JsonResponse
    {
        if (! $approvals->approve($user->id)) {
            throw ValidationException::withMessages(['master' => 'Анкета уже одобрена или её нет.']);
        }

        $this->actions->record($this->actor($request), 'master.approve', 'user', $user->id);

        return response()->json(['data' => ['ok' => true]]);
    }

    public function declineMaster(Request $request, User $user, SpecialistApprovalService $approvals): JsonResponse
    {
        $data = $request->validate(['reason' => ['required', 'string', 'max:500']]);

        if (! $approvals->decline($user->id, $data['reason'])) {
            throw ValidationException::withMessages(['master' => 'Анкета уже отклонена или её нет.']);
        }

        $this->actions->record($this->actor($request), 'master.decline', 'user', $user->id, ['reason' => $data['reason']]);

        return response()->json(['data' => ['ok' => true]]);
    }

    /**
     * Перевод пришёл. Цена и срок нужны только для тарифа компании.
     */
    public function payPurchase(Request $request, Purchase $purchase, PurchaseService $purchases): JsonResponse
    {
        $company = $purchase->kind === PurchaseKind::Company;
        $data = $request->validate([
            'amount_tjs' => [$company ? 'required' : 'prohibited', 'numeric', 'decimal:0,2', 'min:1', 'max:1000000'],
            'period_days' => [$company ? 'required' : 'prohibited', 'integer', 'min:1', 'max:3660'],
        ]);

        $paid = $purchases->markPaid(
            $purchase,
            $request->user(),
            isset($data['amount_tjs']) ? number_format((float) $data['amount_tjs'], 2, '.', '') : null,
            isset($data['period_days']) ? (int) $data['period_days'] : null,
        );

        $this->actions->record($this->actor($request), 'purchase.paid', 'purchase', $paid->id, [
            'kind' => $paid->kind->value,
            'amount' => (string) $paid->amount_tjs,
        ]);

        return response()->json(['data' => ['ok' => true]]);
    }

    public function rejectPurchase(Request $request, Purchase $purchase, PurchaseService $purchases): JsonResponse
    {
        $data = $request->validate(['reason' => ['required', 'string', 'max:500']]);
        $purchases->reject($purchase, $request->user(), $data['reason']);

        $this->actions->record($this->actor($request), 'purchase.reject', 'purchase', $purchase->id, ['reason' => $data['reason']]);

        return response()->json(['data' => ['ok' => true]]);
    }

    /**
     * Скрыть отзыв, на который жалуются, и закрыть жалобу.
     */
    public function hideReview(Request $request, Report $report, ReviewService $reviews): JsonResponse
    {
        $review = $report->reportable;

        if (! $review instanceof Review || ! $reviews->hide($review)) {
            throw ValidationException::withMessages(['report' => 'Отзыв уже скрыт или удалён.']);
        }

        $this->actions->record($this->actor($request), 'review.hide', 'review', $review->id);

        if ($report->status === ReportStatus::Pending) {
            return $this->decideReport($request, $report, ReportStatus::Resolved);
        }

        return response()->json(['data' => ['ok' => true]]);
    }

    public function resolveReport(Request $request, Report $report): JsonResponse
    {
        return $this->decideReport($request, $report, ReportStatus::Resolved);
    }

    public function dismissReport(Request $request, Report $report): JsonResponse
    {
        return $this->decideReport($request, $report, ReportStatus::Dismissed);
    }

    public function contactLead(Request $request, MasterLead $lead): JsonResponse
    {
        if ($lead->status !== 'new') {
            throw ValidationException::withMessages(['lead' => 'Заявка уже обработана.']);
        }

        $lead->update(['status' => 'contacted']);

        $this->actions->record($this->actor($request), 'lead.contacted', 'lead', $lead->id, [
            'status' => 'contacted',
        ]);

        return response()->json(['data' => ['ok' => true]]);
    }

    public function contactRequest(Request $request, ClientRequest $clientRequest): JsonResponse
    {
        if ($clientRequest->status !== 'new') {
            throw ValidationException::withMessages(['request' => 'Заявка уже обработана.']);
        }

        $clientRequest->update(['status' => 'contacted']);

        $this->actions->record($this->actor($request), 'request.contacted', 'request', $clientRequest->id, [
            'status' => 'contacted',
        ]);

        return response()->json(['data' => ['ok' => true]]);
    }

    private function decideReport(Request $request, Report $report, ReportStatus $status): JsonResponse
    {
        if ($report->status !== ReportStatus::Pending) {
            throw ValidationException::withMessages(['report' => 'Жалоба уже обработана.']);
        }

        $report->update([
            'status' => $status,
            'resolved_by' => Auth::id(),
        ]);

        $this->actions->record(
            $this->actor($request),
            $status === ReportStatus::Resolved ? 'report.resolve' : 'report.dismiss',
            'report',
            $report->id,
            ['status' => $status->value],
        );

        return response()->json(['data' => ['ok' => true]]);
    }

    /**
     * Актор действия — текущий пользователь панели (auth:sanctum).
     */
    private function actor(Request $request): ?User
    {
        $user = $request->user();

        return $user instanceof User ? $user : null;
    }

    private function guardMutableUser(User $user): void
    {
        if ($user->role?->canAccessPanel() === true || $user->is(Auth::user())) {
            throw ValidationException::withMessages(['user' => 'Этого пользователя нельзя блокировать отсюда.']);
        }
    }

    /**
     * @return list<array<string, mixed>>
     */
    private function users(): array
    {
        $query = User::query()
            ->with(['city', 'specialistProfile'])
            ->latest();

        $this->totals['users'] = (clone $query)->count();

        return $query
            ->limit(50)
            ->get()
            ->map(fn (User $user): array => self::userRow($user))
            ->all();
    }

    /**
     * @return list<array<string, mixed>>
     */
    private function categories(): array
    {
        $query = Category::query()->orderBy('sort_order')->orderBy('name_ru');

        $this->totals['categories'] = (clone $query)->count();

        return $query->limit(100)->get()
            ->map(fn (Category $category): array => [
                'id' => $category->id,
                'nameRu' => $category->name_ru,
                'nameTg' => $category->name_tg,
                'slug' => $category->slug,
                'active' => (bool) $category->is_active,
            ])
            ->all();
    }

    /**
     * @return list<array<string, mixed>>
     */
    private function orders(): array
    {
        $query = Order::query()->with(['client', 'category', 'city'])->latest();

        $this->totals['orders'] = (clone $query)->count();

        return $query->limit(50)->get()
            ->map(fn (Order $order): array => self::orderRow($order))
            ->all();
    }

    /**
     * @return list<array<string, mixed>>
     */
    private function verifications(): array
    {
        $query = self::verificationQuery();

        $this->totals['verifications'] = (clone $query)->count();

        return $query->limit(50)->get()
            ->map(fn (SpecialistProfile $row): array => self::verificationRow($row))
            ->all();
    }

    /**
     * @return list<array<string, mixed>>
     */
    private function reports(): array
    {
        $query = self::waitingFirst(Report::query()->with('reportable'), 'pending');

        $this->totals['reports'] = (clone $query)->count();

        return $query->limit(50)->get()
            ->map(fn (Report $report): array => self::reportRow($report))
            ->all();
    }

    /**
     * @return list<array<string, mixed>>
     */
    private function leads(): array
    {
        $query = self::waitingFirst(MasterLead::query(), 'new');

        $this->totals['leads'] = (clone $query)->count();

        return $query->limit(50)->get()
            ->map(fn (MasterLead $lead): array => self::leadRow($lead))
            ->all();
    }

    /**
     * @return list<array<string, mixed>>
     */
    private function clientRequests(): array
    {
        $query = self::waitingFirst(ClientRequest::query(), 'new');

        $this->totals['requests'] = (clone $query)->count();

        return self::requestRows($query->limit(50)->get());
    }

    /**
     * @return list<array<string, mixed>>
     */
    private function masters(bool $admin): array
    {
        $query = self::masterQuery();

        $this->totals['masters'] = (clone $query)->count();

        return self::masterRows($query->limit(50)->get(), $admin);
    }

    /**
     * @return list<array<string, mixed>>
     */
    private function purchases(): array
    {
        $query = self::waitingFirst(Purchase::query()->with(['user', 'specialist']), 'pending');

        $this->totals['purchases'] = (clone $query)->count();

        return $query->limit(50)->get()
            ->map(fn (Purchase $row): array => self::purchaseRow($row))
            ->all();
    }
}
