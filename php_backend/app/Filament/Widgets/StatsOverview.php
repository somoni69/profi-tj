<?php

declare(strict_types=1);

namespace App\Filament\Widgets;

use App\Enums\PurchaseStatus;
use App\Enums\ReportStatus;
use App\Filament\Resources\OrderResource;
use App\Filament\Resources\ReportResource;
use App\Filament\Support\AdminAccess;
use App\Modules\Billing\Models\Purchase;
use App\Modules\Orders\Models\Order;
use App\Modules\Reviews\Models\Report;
use App\Support\Admin\AdminTime;
use Filament\Widgets\StatsOverviewWidget;
use Filament\Widgets\StatsOverviewWidget\Stat;

/**
 * Дашборд: заказы за сегодня, оплаты за сегодня, открытые жалобы.
 *
 * Роли (M15): модератор видит только заказы и жалобы; оплаты —
 * только админу, поэтому запрос к ним для модератора вообще не выполняется.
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
            $paidToday = (float) Purchase::query()
                ->where('status', PurchaseStatus::Paid)
                ->where('decided_at', '>=', $todayStart)
                ->where('decided_at', '<', $todayEnd)
                ->sum('amount_tjs');

            $stats[] = Stat::make('Оплачено за сегодня', number_format($paidToday, 2).' TJS')
                ->description('Подтверждённые заявки')
                ->icon('heroicon-o-banknotes')
                ->color('success');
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
