<?php

declare(strict_types=1);

namespace App\Filament\Resources;

use App\Enums\AdminRole;
use App\Enums\InvoiceStatus;
use App\Filament\Resources\PaymentInvoiceResource\Pages;
use App\Filament\Support\Concerns\RequiresAdminRole;
use App\Modules\Billing\Models\PaymentInvoice;
use Filament\Infolists;
use Filament\Infolists\Infolist;
use Filament\Resources\Resource;
use Filament\Tables;
use Filament\Tables\Table;
use Illuminate\Database\Eloquent\Model;

/**
 * Инвойсы эквайринга (read-only): зачисление — только идемпотентным вебхуком
 * через WalletService, руками из админки статусы не меняются.
 */
class PaymentInvoiceResource extends Resource
{
    use RequiresAdminRole;

    protected static ?string $model = PaymentInvoice::class;

    protected static ?string $navigationIcon = 'heroicon-o-receipt-percent';

    protected static ?string $navigationGroup = 'Финансы';

    protected static ?string $navigationLabel = 'Инвойсы';

    protected static ?string $modelLabel = 'инвойс';

    protected static ?string $pluralModelLabel = 'Инвойсы';

    protected static ?int $navigationSort = 2;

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
     * Финансы — только админ (роль M15).
     */
    protected static function requiredAdminRole(): AdminRole
    {
        return AdminRole::Admin;
    }

    public static function infolist(Infolist $infolist): Infolist
    {
        return $infolist->schema([
            Infolists\Components\Section::make('Инвойс')->schema([
                Infolists\Components\TextEntry::make('user.name')->label('Пользователь'),
                Infolists\Components\TextEntry::make('user.phone')->label('Телефон')->copyable(),
                Infolists\Components\TextEntry::make('provider')->label('Провайдер')->badge(),
                Infolists\Components\TextEntry::make('provider_invoice_id')->label('ID у провайдера')->placeholder('—')->copyable(),
                Infolists\Components\TextEntry::make('amount_tjs')->label('Сумма')->suffix(' TJS'),
                Infolists\Components\TextEntry::make('status')
                    ->label('Статус')
                    ->badge()
                    ->formatStateUsing(fn (InvoiceStatus $state): string => match ($state) {
                        InvoiceStatus::Pending => 'Ожидает',
                        InvoiceStatus::Paid => 'Оплачен',
                        InvoiceStatus::Failed => 'Ошибка',
                        InvoiceStatus::Cancelled => 'Отменён',
                    })
                    ->color(fn (InvoiceStatus $state): string => match ($state) {
                        InvoiceStatus::Pending => 'warning',
                        InvoiceStatus::Paid => 'success',
                        InvoiceStatus::Failed => 'danger',
                        InvoiceStatus::Cancelled => 'gray',
                    }),
                Infolists\Components\TextEntry::make('paid_at')->label('Оплачен в')->dateTime('d.m.Y H:i')->placeholder('—'),
                Infolists\Components\TextEntry::make('checkout_url')->label('Checkout URL')->placeholder('—')->copyable()->columnSpanFull(),
                Infolists\Components\TextEntry::make('created_at')->label('Создан')->dateTime('d.m.Y H:i'),
            ])->columns(2),
        ]);
    }

    public static function table(Table $table): Table
    {
        return $table
            ->columns([
                Tables\Columns\TextColumn::make('created_at')
                    ->label('Создан')
                    ->dateTime('d.m.Y H:i')
                    ->sortable(),
                Tables\Columns\TextColumn::make('user.name')
                    ->label('Пользователь')
                    ->searchable(),
                Tables\Columns\TextColumn::make('provider')
                    ->label('Провайдер')
                    ->badge(),
                Tables\Columns\TextColumn::make('amount_tjs')
                    ->label('Сумма')
                    ->suffix(' TJS')
                    ->sortable(),
                Tables\Columns\TextColumn::make('status')
                    ->label('Статус')
                    ->badge()
                    ->formatStateUsing(fn (InvoiceStatus $state): string => match ($state) {
                        InvoiceStatus::Pending => 'Ожидает',
                        InvoiceStatus::Paid => 'Оплачен',
                        InvoiceStatus::Failed => 'Ошибка',
                        InvoiceStatus::Cancelled => 'Отменён',
                    })
                    ->color(fn (InvoiceStatus $state): string => match ($state) {
                        InvoiceStatus::Pending => 'warning',
                        InvoiceStatus::Paid => 'success',
                        InvoiceStatus::Failed => 'danger',
                        InvoiceStatus::Cancelled => 'gray',
                    }),
                Tables\Columns\TextColumn::make('paid_at')
                    ->label('Оплачен в')
                    ->dateTime('d.m.Y H:i')
                    ->placeholder('—')
                    ->sortable(),
            ])
            ->filters([
                Tables\Filters\SelectFilter::make('status')
                    ->label('Статус')
                    ->options([
                        InvoiceStatus::Pending->value => 'Ожидает',
                        InvoiceStatus::Paid->value => 'Оплачен',
                        InvoiceStatus::Failed->value => 'Ошибка',
                        InvoiceStatus::Cancelled->value => 'Отменён',
                    ]),
                Tables\Filters\SelectFilter::make('provider')
                    ->label('Провайдер')
                    ->options([
                        'smartpay' => 'Smartpay',
                        'alif' => 'Alif Business',
                        'dcnext' => 'DC Next',
                        'eskhata' => 'Эсхата',
                    ]),
            ])
            ->actions([
                Tables\Actions\ViewAction::make(),
            ])
            ->defaultSort('created_at', 'desc');
    }

    public static function getPages(): array
    {
        return [
            'index' => Pages\ListPaymentInvoices::route('/'),
            'view' => Pages\ViewPaymentInvoice::route('/{record}'),
        ];
    }
}
