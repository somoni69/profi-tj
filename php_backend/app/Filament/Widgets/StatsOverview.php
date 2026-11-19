<?php

declare(strict_types=1);

namespace App\Filament\Widgets;

use App\Enums\InvoiceStatus;
use App\Enums\OrderStatus;
use App\Enums\ReportStatus;
use App\Enums\VerificationStatus;
use App\Filament\Resources\OrderResource;
use App\Filament\Resources\PassportVerificationResource;
use App\Filament\Resources\PaymentInvoiceResource;
use App\Filament\Resources\ReportResource;
use App\Modules\Billing\Models\PaymentInvoice;
use App\Modules\Orders\Models\Order;
use App\Modules\Reviews\Models\Report;
use App\Modules\Verification\Models\PassportVerification;
use Filament\Widgets\StatsOverviewWidget;
use Filament\Widgets\StatsOverviewWidget\Stat;

/**
 * Дашборд: новые KYC-заявки, заказы за сегодня, пополнения за сегодня,
 * открытые жалобы.
 */
class StatsOverview extends StatsOverviewWidget
{
    protected static ?int $sort = 1;

    // Рендерим сразу (без lazy-плейсхолдера): счётчики дешёвые,
    // а дашборд должен быть виден целиком с первого запроса.
    protected static bool $isLazy = false;

    protected function getStats(): array
    {
        $pendingKyc = PassportVerification::query()
            ->where('status', VerificationStatus::Pending)
            ->count();

        $ordersToday = Order::query()
            ->where('status', OrderStatus::Published)
            ->whereDate('created_at', today())
            ->count();

        $topupsToday = (float) PaymentInvoice::query()
            ->where('status', InvoiceStatus::Paid)
            ->whereDate('paid_at', today())
            ->sum('amount_tjs');

        $openReports = Report::query()
            ->where('status', ReportStatus::Pending)
            ->count();

        return [
            Stat::make('Новые KYC-заявки', (string) $pendingKyc)
                ->description('Ожидают проверки паспорта')
                ->icon('heroicon-o-identification')
                ->color('warning')
                ->url(PassportVerificationResource::getUrl('index')),
            Stat::make('Заказы за сегодня', (string) $ordersToday)
                ->description('Опубликованные сегодня')
                ->icon('heroicon-o-clipboard-document-list')
                ->color('primary')
                ->url(OrderResource::getUrl('index')),
            Stat::make('Пополнения за сегодня', number_format($topupsToday, 2).' TJS')
                ->description('Оплаченные инвойсы')
                ->icon('heroicon-o-banknotes')
                ->color('success')
                ->url(PaymentInvoiceResource::getUrl('index')),
            Stat::make('Открытые жалобы', (string) $openReports)
                ->description('UGC-модерация')
                ->icon('heroicon-o-shield-exclamation')
                ->color('danger')
                ->url(ReportResource::getUrl('index')),
        ];
    }
}
