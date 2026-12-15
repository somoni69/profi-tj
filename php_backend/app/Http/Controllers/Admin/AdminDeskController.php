<?php

declare(strict_types=1);

namespace App\Http\Controllers\Admin;

use App\Enums\InvoiceStatus;
use App\Enums\ReportStatus;
use App\Enums\UserStatus;
use App\Filament\Support\PassportDecision;
use App\Modules\Auth\Models\User;
use App\Modules\Billing\Models\PaymentInvoice;
use App\Modules\Billing\Models\WalletTransaction;
use App\Modules\Catalog\Models\Category;
use App\Modules\Orders\Models\Order;
use App\Modules\Orders\Services\OrderService;
use App\Modules\Reviews\Models\Report;
use App\Modules\Specialist\Models\MasterLead;
use App\Modules\Verification\Models\PassportVerification;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Auth;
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

    public function __construct(private readonly OrderService $orders) {}

    public function show(Request $request): JsonResponse
    {
        $admin = $request->user()->isAdmin();
        $today = now()->toDateString();

        // Модератору админ-коллекции не отдаём — их totals не светим (0),
        // как pendingKyc/topups в stats ниже.
        $this->totals = [
            'users' => 0,
            'categories' => 0,
            'orders' => 0,
            'verifications' => 0,
            'reports' => 0,
            'leads' => 0,
            'invoices' => 0,
            'ledger' => 0,
        ];

        return response()->json([
            'data' => [
                'role' => $admin ? 'admin' : 'moderator',
                'stats' => [
                    'pendingKyc' => $admin ? PassportVerification::query()->where('status', 'pending')->count() : 0,
                    'ordersToday' => Order::query()->whereDate('created_at', $today)->count(),
                    'topupsToday' => $admin
                        ? number_format((float) PaymentInvoice::query()
                            ->where('status', InvoiceStatus::Paid)
                            ->whereDate('paid_at', $today)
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
                'invoices' => $admin ? $this->invoices() : [],
                'ledger' => $admin ? $this->ledger() : [],
                'totals' => $this->totals,
            ],
        ]);
    }

    public function block(User $user): JsonResponse
    {
        $this->guardMutableUser($user);
        if ($user->status !== UserStatus::Active) {
            throw ValidationException::withMessages(['user' => 'Пользователь уже не активен.']);
        }

        $user->update(['status' => UserStatus::Blocked]);
        $user->tokens()->delete();

        return response()->json(['data' => ['ok' => true]]);
    }

    public function unblock(User $user): JsonResponse
    {
        $this->guardMutableUser($user);
        if ($user->status !== UserStatus::Blocked) {
            throw ValidationException::withMessages(['user' => 'Пользователь не заблокирован.']);
        }

        $user->update(['status' => UserStatus::Active]);

        return response()->json(['data' => ['ok' => true]]);
    }

    public function toggleCategory(Request $request, Category $category): JsonResponse
    {
        $data = $request->validate(['active' => ['required', 'boolean']]);
        $category->update(['is_active' => $data['active']]);

        return response()->json(['data' => ['ok' => true]]);
    }

    public function cancelOrder(Order $order): JsonResponse
    {
        $this->orders->cancelByAdmin($order);

        return response()->json(['data' => ['ok' => true]]);
    }

    public function approveKyc(PassportVerification $verification): JsonResponse
    {
        if (! PassportDecision::approve($verification)) {
            throw ValidationException::withMessages(['verification' => 'Заявка уже обработана.']);
        }

        return response()->json(['data' => ['ok' => true]]);
    }

    public function rejectKyc(Request $request, PassportVerification $verification): JsonResponse
    {
        $data = $request->validate(['reason' => ['required', 'string', 'max:500']]);
        if (! PassportDecision::reject($verification, $data['reason'])) {
            throw ValidationException::withMessages(['verification' => 'Заявка уже обработана.']);
        }

        return response()->json(['data' => ['ok' => true]]);
    }

    public function resolveReport(Report $report): JsonResponse
    {
        return $this->decideReport($report, ReportStatus::Resolved);
    }

    public function dismissReport(Report $report): JsonResponse
    {
        return $this->decideReport($report, ReportStatus::Dismissed);
    }

    public function contactLead(MasterLead $lead): JsonResponse
    {
        if ($lead->status !== 'new') {
            throw ValidationException::withMessages(['lead' => 'Заявка уже обработана.']);
        }

        $lead->update(['status' => 'contacted']);

        return response()->json(['data' => ['ok' => true]]);
    }

    private function decideReport(Report $report, ReportStatus $status): JsonResponse
    {
        if ($report->status !== ReportStatus::Pending) {
            throw ValidationException::withMessages(['report' => 'Жалоба уже обработана.']);
        }

        $report->update([
            'status' => $status,
            'resolved_by' => Auth::id(),
        ]);

        return response()->json(['data' => ['ok' => true]]);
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
            ->map(fn (User $user): array => [
                'id' => $user->id,
                'name' => $user->name ?? '',
                'phone' => $user->phone ?? '',
                'role' => $user->active_role?->value ?? 'client',
                'status' => $user->status?->value ?? 'active',
                'city' => $user->city?->name_ru ?? '',
                'verified' => (bool) $user->specialistProfile?->is_verified_passport,
                'isAdmin' => $user->isAdmin(),
                'panel' => $user->role?->canAccessPanel() === true,
            ])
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
                'leadPrice' => number_format((float) $category->lead_price_tjs, 2, '.', ''),
                'contactPrice' => number_format((float) $category->contact_open_price_tjs, 2, '.', ''),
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
            ->map(fn (Order $order): array => [
                'id' => $order->id,
                'title' => $order->title,
                'clientName' => $order->client?->name ?? 'Удалённый аккаунт',
                'category' => $order->category?->name_ru ?? '',
                'city' => $order->city?->name_ru ?? '',
                'status' => $order->status->value,
                'budget' => $order->budget_tjs !== null ? number_format((float) $order->budget_tjs, 2, '.', '') : null,
                'createdOn' => $order->created_at?->toDateString() ?? '',
            ])
            ->all();
    }

    /**
     * @return list<array<string, mixed>>
     */
    private function verifications(): array
    {
        $query = PassportVerification::query()->with('user')->latest();

        $this->totals['verifications'] = (clone $query)->count();

        return $query->limit(50)->get()
            ->map(fn (PassportVerification $row): array => [
                'id' => $row->id,
                'userName' => $row->user?->name ?? '',
                'phone' => $row->user?->phone ?? '',
                'status' => $row->status->value,
                'submittedOn' => $row->created_at?->toDateString() ?? '',
                'reason' => $row->rejection_reason,
            ])
            ->all();
    }

    /**
     * @return list<array<string, mixed>>
     */
    private function reports(): array
    {
        $query = Report::query()->with('reportable')->latest();

        $this->totals['reports'] = (clone $query)->count();

        return $query->limit(50)->get()
            ->map(function (Report $report): array {
                $target = $report->reportable;
                $label = match (true) {
                    $target instanceof User => $target->name ?: 'Пользователь',
                    $target instanceof Order => $target->title,
                    default => $target !== null ? 'Объект' : 'Объект удалён',
                };

                return [
                    'id' => $report->id,
                    'target' => $label,
                    'reason' => $report->reason->value,
                    'status' => $report->status->value,
                    'comment' => $report->comment ?? '',
                    'createdOn' => $report->created_at?->toDateString() ?? '',
                ];
            })
            ->all();
    }

    /**
     * @return list<array<string, mixed>>
     */
    private function leads(): array
    {
        $query = MasterLead::query()->latest();

        $this->totals['leads'] = (clone $query)->count();

        return $query->limit(50)->get()
            ->map(fn (MasterLead $lead): array => [
                'id' => $lead->id,
                'name' => $lead->name,
                'phone' => $lead->phone,
                'city' => $lead->city_slug,
                'category' => $lead->category_slug,
                'status' => $lead->status,
                'createdOn' => $lead->created_at?->toDateString() ?? '',
            ])
            ->all();
    }

    /**
     * @return list<array<string, mixed>>
     */
    private function invoices(): array
    {
        $query = PaymentInvoice::query()->with('user')->latest();

        $this->totals['invoices'] = (clone $query)->count();

        return $query->limit(50)->get()
            ->map(fn (PaymentInvoice $invoice): array => [
                'id' => $invoice->id,
                'userName' => $invoice->user?->name ?? '',
                'provider' => $invoice->provider,
                'amount' => number_format((float) $invoice->amount_tjs, 2, '.', ''),
                'status' => $invoice->status->value,
                'paidOn' => $invoice->paid_at?->toDateString(),
            ])
            ->all();
    }

    /**
     * @return list<array<string, mixed>>
     */
    private function ledger(): array
    {
        $query = WalletTransaction::query()->with('user')->latest();

        $this->totals['ledger'] = (clone $query)->count();

        return $query->limit(50)->get()
            ->map(fn (WalletTransaction $row): array => [
                'id' => $row->id,
                'userName' => $row->user?->name ?? '',
                'type' => $row->type->value,
                'amount' => number_format((float) $row->amount_tjs, 2, '.', ''),
                'balanceType' => $row->balance_type->value,
                'balanceAfter' => number_format((float) $row->balance_after_tjs, 2, '.', ''),
                'description' => $row->description ?? '',
                'createdOn' => $row->created_at?->toDateString() ?? '',
            ])
            ->all();
    }
}
