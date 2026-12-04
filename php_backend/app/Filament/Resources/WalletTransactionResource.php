<?php

declare(strict_types=1);

namespace App\Filament\Resources;

use App\Enums\AdminRole;
use App\Enums\BalanceType;
use App\Enums\WalletTransactionType;
use App\Filament\Resources\WalletTransactionResource\Pages;
use App\Filament\Support\Concerns\RequiresAdminRole;
use App\Modules\Billing\Models\WalletTransaction;
use Filament\Forms;
use Filament\Infolists;
use Filament\Infolists\Infolist;
use Filament\Resources\Resource;
use Filament\Tables;
use Filament\Tables\Table;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Database\Eloquent\Model;

/**
 * READ-ONLY ledger (wallet_transactions). Никаких create/edit/delete —
 * неизменяемость гарантируется и на уровне модели (RuntimeException).
 */
class WalletTransactionResource extends Resource
{
    use RequiresAdminRole;

    protected static ?string $model = WalletTransaction::class;

    protected static ?string $navigationIcon = 'heroicon-o-banknotes';

    protected static ?string $navigationGroup = 'Финансы';

    protected static ?string $navigationLabel = 'Ledger (операции)';

    protected static ?string $modelLabel = 'операция';

    protected static ?string $pluralModelLabel = 'Ledger (операции)';

    protected static ?int $navigationSort = 1;

    public static function canCreate(): bool
    {
        return false;
    }

    public static function canEdit(Model $record): bool
    {
        return false;
    }

    public static function canDelete(Model $record): bool
    {
        return false;
    }

    public static function canDeleteAny(): bool
    {
        return false;
    }

    /**
     * Ledger — только админ (роль M15).
     */
    protected static function requiredAdminRole(): AdminRole
    {
        return AdminRole::Admin;
    }

    public static function infolist(Infolist $infolist): Infolist
    {
        return $infolist->schema([
            Infolists\Components\Section::make('Операция ledger')->schema([
                Infolists\Components\TextEntry::make('user.name')->label('Пользователь'),
                Infolists\Components\TextEntry::make('user.phone')->label('Телефон')->copyable(),
                Infolists\Components\TextEntry::make('type')
                    ->label('Тип')
                    ->badge()
                    ->formatStateUsing(fn (WalletTransactionType $state): string => self::typeLabel($state)),
                Infolists\Components\TextEntry::make('amount_tjs')
                    ->label('Сумма')
                    ->suffix(' TJS')
                    ->color(fn (string $state): string => ((float) $state) >= 0 ? 'success' : 'danger'),
                Infolists\Components\TextEntry::make('balance_type')
                    ->label('Баланс')
                    ->badge()
                    ->formatStateUsing(fn (BalanceType $state): string => $state === BalanceType::Bonus ? 'Бонусный' : 'Основной')
                    ->color(fn (BalanceType $state): string => $state === BalanceType::Bonus ? 'warning' : 'primary'),
                Infolists\Components\TextEntry::make('balance_after_tjs')->label('Баланс после')->suffix(' TJS'),
                Infolists\Components\TextEntry::make('reference_type')->label('Reference type')->placeholder('—'),
                Infolists\Components\TextEntry::make('reference_id')->label('Reference ID')->placeholder('—')->copyable(),
                Infolists\Components\TextEntry::make('description')->label('Описание')->columnSpanFull(),
                Infolists\Components\TextEntry::make('created_at')->label('Дата')->dateTime('d.m.Y H:i:s'),
            ])->columns(2),
        ]);
    }

    public static function table(Table $table): Table
    {
        return $table
            ->columns([
                Tables\Columns\TextColumn::make('created_at')
                    ->label('Дата')
                    ->dateTime('d.m.Y H:i')
                    ->sortable(),
                Tables\Columns\TextColumn::make('user.name')
                    ->label('Пользователь')
                    ->searchable()
                    ->sortable(),
                Tables\Columns\TextColumn::make('user.phone')
                    ->label('Телефон')
                    ->searchable()
                    ->toggleable(isToggledHiddenByDefault: true),
                Tables\Columns\TextColumn::make('type')
                    ->label('Тип')
                    ->badge()
                    ->formatStateUsing(fn (WalletTransactionType $state): string => self::typeLabel($state)),
                Tables\Columns\TextColumn::make('amount_tjs')
                    ->label('Сумма')
                    ->suffix(' TJS')
                    ->sortable()
                    ->color(fn (string $state): string => ((float) $state) >= 0 ? 'success' : 'danger')
                    ->summarize(Tables\Columns\Summarizers\Sum::make()->label('Сумма, TJS')),
                Tables\Columns\TextColumn::make('balance_type')
                    ->label('Баланс')
                    ->badge()
                    ->formatStateUsing(fn (BalanceType $state): string => $state === BalanceType::Bonus ? 'Бонусный' : 'Основной')
                    ->color(fn (BalanceType $state): string => $state === BalanceType::Bonus ? 'warning' : 'primary'),
                Tables\Columns\TextColumn::make('balance_after_tjs')
                    ->label('Баланс после')
                    ->suffix(' TJS'),
                Tables\Columns\TextColumn::make('description')
                    ->label('Описание')
                    ->limit(40)
                    ->toggleable(),
            ])
            ->filters([
                Tables\Filters\SelectFilter::make('type')
                    ->label('Тип')
                    ->options(collect(WalletTransactionType::cases())
                        ->mapWithKeys(fn (WalletTransactionType $t): array => [$t->value => self::typeLabel($t)])
                        ->all()),
                Tables\Filters\SelectFilter::make('user_id')
                    ->label('Пользователь')
                    ->relationship('user', 'name')
                    ->searchable()
                    ->preload(),
                Tables\Filters\Filter::make('created_at')
                    ->form([
                        Forms\Components\DatePicker::make('from')->label('С даты'),
                        Forms\Components\DatePicker::make('until')->label('По дату'),
                    ])
                    ->query(function (Builder $query, array $data): Builder {
                        return $query
                            ->when($data['from'] ?? null, fn (Builder $q, $date) => $q->whereDate('created_at', '>=', $date))
                            ->when($data['until'] ?? null, fn (Builder $q, $date) => $q->whereDate('created_at', '<=', $date));
                    })
                    ->indicateUsing(function (array $data): array {
                        $indicators = [];
                        if ($data['from'] ?? null) {
                            $indicators['from'] = 'с '.$data['from'];
                        }
                        if ($data['until'] ?? null) {
                            $indicators['until'] = 'по '.$data['until'];
                        }

                        return $indicators;
                    }),
            ])
            ->actions([
                Tables\Actions\ViewAction::make(),
            ])
            ->defaultSort('created_at', 'desc');
    }

    public static function typeLabel(WalletTransactionType $type): string
    {
        return match ($type) {
            WalletTransactionType::Topup => 'Пополнение',
            WalletTransactionType::BidCharge => 'Списание за отклик',
            WalletTransactionType::BidRefund => 'Возврат отклика',
            WalletTransactionType::VipBoost => 'VIP-буст',
            WalletTransactionType::Subscription => 'Абонемент',
            WalletTransactionType::AccountClosure => 'Закрытие аккаунта',
        };
    }

    public static function getPages(): array
    {
        return [
            'index' => Pages\ListWalletTransactions::route('/'),
            'view' => Pages\ViewWalletTransaction::route('/{record}'),
        ];
    }
}
