<?php

declare(strict_types=1);

namespace App\Filament\Resources;

use App\Enums\AdminRole;
use App\Enums\OrderStatus;
use App\Filament\Resources\OrderResource\Pages;
use App\Filament\Resources\OrderResource\RelationManagers\BidsRelationManager;
use App\Filament\Support\AdminAccess;
use App\Filament\Support\Concerns\RequiresAdminRole;
use App\Modules\Orders\Models\Order;
use App\Modules\Orders\Services\OrderService;
use App\Support\Admin\AdminActionLog;
use Filament\Actions;
use Filament\Infolists;
use Filament\Infolists\Infolist;
use Filament\Notifications\Notification;
use Filament\Resources\Resource;
use Filament\Tables;
use Filament\Tables\Table;
use Illuminate\Database\Eloquent\Model;

/**
 * Заказы: просмотр + отмена админом. Создание/редактирование — через API
 * клиента; возвраты откликов при отмене обрабатывает модуль Orders/Billing.
 */
class OrderResource extends Resource
{
    use RequiresAdminRole;

    protected static ?string $model = Order::class;

    protected static ?string $navigationIcon = 'heroicon-o-clipboard-document-list';

    protected static ?string $navigationGroup = 'Заказы';

    protected static ?string $navigationLabel = 'Заказы';

    protected static ?string $modelLabel = 'заказ';

    protected static ?string $pluralModelLabel = 'Заказы';

    protected static ?int $navigationSort = 1;

    protected static ?string $recordTitleAttribute = 'title';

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
     * Заказы видит и модератор (роль M15), но отменять (и любые другие
     * действия) может только админ — см. видимость cancelAction.
     */
    protected static function requiredAdminRole(): AdminRole
    {
        return AdminRole::Moderator;
    }

    public static function infolist(Infolist $infolist): Infolist
    {
        return $infolist->schema([
            Infolists\Components\Section::make('Заказ')->schema([
                Infolists\Components\TextEntry::make('title')->label('Заголовок')->columnSpanFull(),
                Infolists\Components\TextEntry::make('description')->label('Описание')->columnSpanFull(),
                Infolists\Components\TextEntry::make('client.name')->label('Заказчик'),
                Infolists\Components\TextEntry::make('client.phone')
                    ->label('Телефон')
                    ->copyable()
                    ->visible(fn (): bool => AdminAccess::isAdmin()),
                Infolists\Components\TextEntry::make('category.name_ru')->label('Категория'),
                Infolists\Components\TextEntry::make('city.name_ru')->label('Город'),
                Infolists\Components\TextEntry::make('district.name_ru')->label('Район')->placeholder('—'),
                Infolists\Components\TextEntry::make('budget_tjs')
                    ->label('Бюджет')
                    ->suffix(' TJS')
                    ->placeholder('Договорная'),
                Infolists\Components\TextEntry::make('status')
                    ->label('Статус')
                    ->badge()
                    ->formatStateUsing(fn (OrderStatus $state): string => match ($state) {
                        OrderStatus::Published => 'Опубликован',
                        OrderStatus::InProgress => 'В работе',
                        OrderStatus::Completed => 'Завершён',
                        OrderStatus::Cancelled => 'Отменён',
                    })
                    ->color(fn (OrderStatus $state): string => match ($state) {
                        OrderStatus::Published => 'primary',
                        OrderStatus::InProgress => 'warning',
                        OrderStatus::Completed => 'success',
                        OrderStatus::Cancelled => 'danger',
                    }),
                Infolists\Components\TextEntry::make('urgency')
                    ->label('Срочность')
                    ->formatStateUsing(fn ($state) => match ($state?->value ?? $state) {
                        'urgent' => 'Срочно',
                        'today' => 'Сегодня',
                        default => 'Гибко',
                    }),
                Infolists\Components\TextEntry::make('bids_count')->label('Откликов'),
                Infolists\Components\TextEntry::make('chosenSpecialist.name')->label('Выбранный мастер')->placeholder('—'),
                Infolists\Components\TextEntry::make('address_text')
                    ->label('Адрес')
                    ->placeholder('—')
                    ->visible(fn (): bool => AdminAccess::isAdmin()),
                Infolists\Components\TextEntry::make('desired_date')->label('Желаемая дата')->dateTime('d.m.Y H:i')->placeholder('—'),
                Infolists\Components\TextEntry::make('created_at')->label('Создан')->dateTime('d.m.Y H:i'),
            ])->columns(2),
        ]);
    }

    public static function table(Table $table): Table
    {
        return $table
            ->columns([
                Tables\Columns\TextColumn::make('title')
                    ->label('Заголовок')
                    ->searchable()
                    ->limit(40),
                Tables\Columns\TextColumn::make('client.name')
                    ->label('Заказчик')
                    ->searchable(),
                Tables\Columns\TextColumn::make('category.name_ru')
                    ->label('Категория')
                    ->toggleable(),
                Tables\Columns\TextColumn::make('city.name_ru')
                    ->label('Город'),
                Tables\Columns\TextColumn::make('status')
                    ->label('Статус')
                    ->badge()
                    ->formatStateUsing(fn (OrderStatus $state): string => match ($state) {
                        OrderStatus::Published => 'Опубликован',
                        OrderStatus::InProgress => 'В работе',
                        OrderStatus::Completed => 'Завершён',
                        OrderStatus::Cancelled => 'Отменён',
                    })
                    ->color(fn (OrderStatus $state): string => match ($state) {
                        OrderStatus::Published => 'primary',
                        OrderStatus::InProgress => 'warning',
                        OrderStatus::Completed => 'success',
                        OrderStatus::Cancelled => 'danger',
                    }),
                Tables\Columns\TextColumn::make('budget_tjs')
                    ->label('Бюджет')
                    ->suffix(' TJS')
                    ->placeholder('Договорная')
                    ->sortable(),
                Tables\Columns\TextColumn::make('bids_count')
                    ->label('Откликов')
                    ->sortable(),
                Tables\Columns\TextColumn::make('created_at')
                    ->label('Создан')
                    ->dateTime('d.m.Y H:i')
                    ->sortable(),
            ])
            ->filters([
                Tables\Filters\SelectFilter::make('status')
                    ->label('Статус')
                    ->options([
                        OrderStatus::Published->value => 'Опубликован',
                        OrderStatus::InProgress->value => 'В работе',
                        OrderStatus::Completed->value => 'Завершён',
                        OrderStatus::Cancelled->value => 'Отменён',
                    ]),
                Tables\Filters\SelectFilter::make('city_id')
                    ->label('Город')
                    ->relationship('city', 'name_ru')
                    ->searchable()
                    ->preload(),
                Tables\Filters\SelectFilter::make('category_id')
                    ->label('Категория')
                    ->relationship('category', 'name_ru')
                    ->searchable()
                    ->preload(),
            ])
            ->actions([
                Tables\Actions\ViewAction::make(),
                static::cancelAction(),
            ])
            ->defaultSort('created_at', 'desc');
    }

    public static function cancelAction(): Tables\Actions\Action
    {
        return static::cancelConfigurator()(Tables\Actions\Action::make('cancel'));
    }

    public static function cancelPageAction(): Actions\Action
    {
        return static::cancelConfigurator()(Actions\Action::make('cancel'));
    }

    /**
     * Отмена заказа админом — только для админа (роль M15): модератор
     * смотрит заказы, но не трогает их. Статус заказа меняет только
     * OrderService::cancelByAdmin() — напрямую статус не пишем.
     */
    protected static function cancelConfigurator(): \Closure
    {
        return fn (Tables\Actions\Action|Actions\Action $action) => $action
            ->label('Отменить заказ')
            ->icon('heroicon-o-x-mark')
            ->color('danger')
            ->requiresConfirmation()
            ->modalHeading('Отменить заказ админом?')
            ->modalDescription('Заказ перейдёт в статус «Отменён». Возвраты платных откликов обрабатывает биллинг.')
            ->visible(fn (Order $record): bool => AdminAccess::isAdmin()
                && ! in_array($record->status, [OrderStatus::Cancelled, OrderStatus::Completed], true))
            ->action(function (Order $record): void {
                if (! AdminAccess::isAdmin()) {
                    Notification::make()
                        ->danger()
                        ->title('Недостаточно прав')
                        ->body('Отменять заказы может только администратор.')
                        ->send();

                    return;
                }

                if (in_array($record->status, [OrderStatus::Cancelled, OrderStatus::Completed], true)) {
                    Notification::make()
                        ->danger()
                        ->title('Заказ нельзя отменить')
                        ->body('Заказ уже завершён или отменён.')
                        ->send();

                    return;
                }

                app(OrderService::class)->cancelByAdmin($record);

                // Журнал действий админа: только после успешной отмены.
                app(AdminActionLog::class)->record(AdminAccess::user(), 'order.cancel', 'order', $record->id, [
                    'status' => OrderStatus::Cancelled->value,
                ]);

                Notification::make()
                    ->success()
                    ->title('Заказ отменён')
                    ->body('Платные отклики без открытых контактов возвращены мастерам.')
                    ->send();
            });
    }

    public static function getRelations(): array
    {
        return [
            BidsRelationManager::class,
        ];
    }

    public static function getPages(): array
    {
        return [
            'index' => Pages\ListOrders::route('/'),
            'view' => Pages\ViewOrder::route('/{record}'),
        ];
    }
}
