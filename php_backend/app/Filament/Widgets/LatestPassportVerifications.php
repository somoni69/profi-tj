<?php

declare(strict_types=1);

namespace App\Filament\Widgets;

use App\Enums\VerificationStatus;
use App\Filament\Resources\PassportVerificationResource;
use App\Filament\Support\AdminAccess;
use App\Modules\Verification\Models\PassportVerification;
use Filament\Tables;
use Filament\Tables\Table;
use Filament\Widgets\TableWidget;

/**
 * Последние KYC-заявки на дашборде; клик по строке — просмотр в ресурсе.
 *
 * Видно только админу (роль M15): в таблице имена и телефоны мастеров.
 */
class LatestPassportVerifications extends TableWidget
{
    protected static ?int $sort = 2;

    protected static bool $isLazy = false;

    protected int|string|array $columnSpan = 'full';

    protected static ?string $heading = 'Последние заявки на проверку';

    public static function canView(): bool
    {
        return AdminAccess::isAdmin();
    }

    public function table(Table $table): Table
    {
        return $table
            ->query(
                PassportVerification::query()
                    ->with(['user', 'reviewer'])
                    ->latest()
            )
            ->columns([
                Tables\Columns\TextColumn::make('user.name')
                    ->label('Мастер'),
                Tables\Columns\TextColumn::make('user.phone')
                    ->label('Телефон'),
                Tables\Columns\TextColumn::make('status')
                    ->label('Статус')
                    ->badge()
                    ->formatStateUsing(fn (VerificationStatus $state): string => match ($state) {
                        VerificationStatus::Pending => 'На проверке',
                        VerificationStatus::Approved => 'Проверено',
                        VerificationStatus::Rejected => 'Отклонена',
                    })
                    ->color(fn (VerificationStatus $state): string => match ($state) {
                        VerificationStatus::Pending => 'warning',
                        VerificationStatus::Approved => 'success',
                        VerificationStatus::Rejected => 'danger',
                    }),
                Tables\Columns\TextColumn::make('created_at')
                    ->label('Подана')
                    ->dateTime('d.m.Y H:i'),
            ])
            ->filters([])
            ->actions([])
            ->bulkActions([])
            ->recordUrl(fn (PassportVerification $record): string => PassportVerificationResource::getUrl('view', ['record' => $record]))
            ->paginated([5])
            ->defaultPaginationPageOption(5)
            ->emptyStateHeading('Заявок пока нет');
    }
}
