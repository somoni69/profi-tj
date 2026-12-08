<?php

declare(strict_types=1);

namespace App\Filament\Resources\OrderResource\RelationManagers;

use App\Enums\BidStatus;
use App\Filament\Support\AdminAccess;
use Filament\Resources\RelationManagers\RelationManager;
use Filament\Tables;
use Filament\Tables\Table;

/**
 * Отклики мастеров на заказ (read-only).
 */
class BidsRelationManager extends RelationManager
{
    protected static string $relationship = 'bids';

    protected static ?string $title = 'Отклики мастеров';

    protected static ?string $modelLabel = 'отклик';

    protected static ?string $pluralModelLabel = 'Отклики';

    public function isReadOnly(): bool
    {
        return true;
    }

    public function table(Table $table): Table
    {
        return $table
            ->columns([
                Tables\Columns\TextColumn::make('specialist.name')
                    ->label('Мастер')
                    ->searchable(),
                Tables\Columns\TextColumn::make('specialist.phone')
                    ->label('Телефон')
                    ->visible(fn (): bool => AdminAccess::isAdmin()),
                Tables\Columns\TextColumn::make('proposed_price_tjs')
                    ->label('Цена')
                    ->suffix(' TJS')
                    ->placeholder('—'),
                Tables\Columns\TextColumn::make('paid_amount_tjs')
                    ->label('Списано за отклик')
                    ->suffix(' TJS'),
                Tables\Columns\TextColumn::make('status')
                    ->label('Статус')
                    ->badge()
                    ->formatStateUsing(fn (BidStatus $state): string => match ($state) {
                        BidStatus::Sent => 'Отправлен',
                        BidStatus::ViewedByClient => 'Просмотрен',
                        BidStatus::ContactsExchanged => 'Контакты открыты',
                        BidStatus::Accepted => 'Принят',
                        BidStatus::Rejected => 'Отклонён',
                        BidStatus::Refunded => 'Возврат',
                    }),
                Tables\Columns\TextColumn::make('message')
                    ->label('Комментарий')
                    ->limit(50)
                    ->toggleable(),
                Tables\Columns\TextColumn::make('created_at')
                    ->label('Дата')
                    ->dateTime('d.m.Y H:i')
                    ->sortable(),
            ])
            ->defaultSort('created_at', 'desc');
    }
}
