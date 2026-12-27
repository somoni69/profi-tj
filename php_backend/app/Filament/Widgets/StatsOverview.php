<?php

declare(strict_types=1);

namespace App\Filament\Widgets;

use App\Enums\InvoiceStatus;
use App\Enums\ReportStatus;
use App\Enums\VerificationStatus;
use App\Filament\Resources\OrderResource;
use App\Filament\Resources\PassportVerificationResource;
use App\Filament\Resources\PaymentInvoiceResource;
use App\Filament\Resources\ReportResource;
use App\Filament\Support\AdminAccess;
use App\Modules\Billing\Models\PaymentInvoice;
use App\Modules\Orders\Models\Order;
use App\Modules\Reviews\Models\Report;
use App\Modules\Verification\Models\PassportVerification;
use App\Support\Admin\AdminTime;
use Filament\Widgets\StatsOverviewWidget;
use Filament\Widgets\StatsOverviewWidget\Stat;

/**
 * Дашборд: новые KYC-заявки, заказы за сегодня, пополнения за сегодня,
 * открытые жалобы.
 *
 * Роли (M15): модератор видит только заказы и жалобы; KYC-заявки и
 * пополнения (финансы) — только админу, поэтому запросы к этим таблицам
 * для модератора вообще не выполняются.
 */
class StatsOverview extends StatsOverviewWidget
{
    protected static ?int $sort = 1;

    // Рендерим сразу (без lazy-плейсхолдера): счётчики дешёвые,
    // а дашборд должен быть виден целиком с первого запроса.
    protected static bool $isLazy = false;

    protected function getStats(): array
    {
        $isAdmin = AdminAccess::isAdmin();
        [$todayStart, $todayEnd] = AdminTime::today();

        $stats = [];

        if ($isAdmin) {
            $pendingKyc = PassportVerification::query()
                ->where('status', VerificationStatus::Pending)
                ->count();

            $stats[] = Stat::make('Новые заявки на проверку', (string) $pendingKyc)
                ->description('Ожидают проверки')
                ->icon('heroicon-o-identification')
                ->color('warning')
                ->url(PassportVerificationResource::getUrl('index'));
        }

        $ordersToday = Order::query()
            ->where('created_at', '>=', $todayStart)
            ->where('created_at', '<', $todayEnd)
            ->count();

        $stats[] = Stat::make('Заказы за сегодня', (string) $ordersToday)
            ->description('Все созданные сегодня')
            ->icon('heroicon-o-clipboard-document-list')
            ->color('primary')
            ->url(OrderResource::getUrl('index'));

        if ($isAdmin) {
            $topupsToday = (float) PaymentInvoice::query()
                ->where('status', InvoiceStatus::Paid)
                ->where('paid_at', '>=', $todayStart)
                ->where('paid_at', '<', $todayEnd)
                ->sum('amount_tjs');

            $stats[] = Stat::make('Пополнения за сегодня', number_format($topupsToday, 2).' TJS')
                ->description('Оплаченные инвойсы')
                ->icon('heroicon-o-banknotes')
                ->color('success')
                ->url(PaymentInvoiceResource::getUrl('index'));
        }

        $openReports = Report::query()
            ->where('status', ReportStatus::Pending)
            ->count();

        $stats[] = Stat::make('Открытые жалобы', (string) $openReports)
            ->description('UGC-модерация')
            ->icon('heroicon-o-shield-exclamation')
            ->color('danger')
            ->url(ReportResource::getUrl('index'));

        return $stats;
    }
}
