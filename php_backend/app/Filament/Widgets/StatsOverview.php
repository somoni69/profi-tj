<?php

declare(strict_types=1);

namespace App\Filament\Widgets;

use App\Enums\ReportStatus;
use App\Filament\Resources\OrderResource;
use App\Filament\Resources\ReportResource;
use App\Modules\Orders\Models\Order;
use App\Modules\Reviews\Models\Report;
use App\Support\Admin\AdminTime;
use Filament\Widgets\StatsOverviewWidget;
use Filament\Widgets\StatsOverviewWidget\Stat;

/**
 * Дашборд: заказы за сегодня и открытые жалобы.
 */
class StatsOverview extends StatsOverviewWidget
{
    protected static ?int $sort = 1;

    // Рендерим сразу (без lazy-плейсхолдера): счётчики дешёвые,
    // а дашборд должен быть виден целиком с первого запроса.
    protected static bool $isLazy = false;

    protected function getStats(): array
    {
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
