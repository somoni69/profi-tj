<?php

declare(strict_types=1);

namespace App\Filament\Resources;

use App\Enums\AdminRole;
use App\Filament\Resources\MasterLeadResource\Pages;
use App\Filament\Support\AdminAccess;
use App\Filament\Support\Concerns\RequiresAdminRole;
use App\Modules\Specialist\Models\MasterLead;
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
 * Предрегистрации мастеров с SEO-лендинга (POST /api/v1/leads).
 * Статусы: new → contacted → registered (registered ставит модуль Specialist).
 */
class MasterLeadResource extends Resource
{
    use RequiresAdminRole;

    protected static ?string $model = MasterLead::class;

    protected static ?string $navigationIcon = 'heroicon-o-user-plus';

    protected static ?string $navigationGroup = 'Пользователи';

    protected static ?string $navigationLabel = 'Предрегистрации';

    protected static ?string $modelLabel = 'предрегистрация';

    protected static ?string $pluralModelLabel = 'Предрегистрации';

    protected static ?int $navigationSort = 2;

    protected static ?string $recordTitleAttribute = 'name';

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
     * Предрегистрации (телефоны) — только админ (роль M15).
     */
    protected static function requiredAdminRole(): AdminRole
    {
        return AdminRole::Admin;
    }

    public static function infolist(Infolist $infolist): Infolist
    {
        return $infolist->schema([
            Infolists\Components\Section::make('Заявка с лендинга')->schema([
                Infolists\Components\TextEntry::make('name')->label('Имя'),
                Infolists\Components\TextEntry::make('phone')->label('Телефон')->copyable(),
                Infolists\Components\TextEntry::make('city_slug')->label('Город (slug)'),
                Infolists\Components\TextEntry::make('category_slug')->label('Категория (slug)'),
                Infolists\Components\TextEntry::make('experience_years')->label('Опыт, лет')->placeholder('—'),
                Infolists\Components\TextEntry::make('status')
                    ->label('Статус')
                    ->badge()
                    ->formatStateUsing(fn (string $state): string => match ($state) {
                        'new' => 'Новая',
                        'contacted' => 'Связались',
                        'registered' => 'Зарегистрирован',
                        default => $state,
                    })
                    ->color(fn (string $state): string => match ($state) {
                        'new' => 'warning',
                        'contacted' => 'primary',
                        'registered' => 'success',
                        default => 'gray',
                    }),
                Infolists\Components\TextEntry::make('comment')->label('Комментарий')->placeholder('—')->columnSpanFull(),
                Infolists\Components\TextEntry::make('created_at')->label('Подана')->dateTime('d.m.Y H:i'),
            ])->columns(2),
        ]);
    }

    public static function table(Table $table): Table
    {
        return $table
            ->columns([
                Tables\Columns\TextColumn::make('name')
                    ->label('Имя')
                    ->searchable()
                    ->sortable(),
                Tables\Columns\TextColumn::make('phone')
                    ->label('Телефон')
                    ->searchable()
                    ->copyable(),
                Tables\Columns\TextColumn::make('city_slug')->label('Город'),
                Tables\Columns\TextColumn::make('category_slug')->label('Категория'),
                Tables\Columns\TextColumn::make('experience_years')
                    ->label('Опыт, лет')
                    ->placeholder('—')
                    ->sortable(),
                Tables\Columns\TextColumn::make('status')
                    ->label('Статус')
                    ->badge()
                    ->formatStateUsing(fn (string $state): string => match ($state) {
                        'new' => 'Новая',
                        'contacted' => 'Связались',
                        'registered' => 'Зарегистрирован',
                        default => $state,
                    })
                    ->color(fn (string $state): string => match ($state) {
                        'new' => 'warning',
                        'contacted' => 'primary',
                        'registered' => 'success',
                        default => 'gray',
                    }),
                Tables\Columns\TextColumn::make('created_at')
                    ->label('Подана')
                    ->dateTime('d.m.Y H:i')
                    ->sortable(),
            ])
            ->filters([
                Tables\Filters\SelectFilter::make('status')
                    ->label('Статус')
                    ->options([
                        'new' => 'Новая',
                        'contacted' => 'Связались',
                        'registered' => 'Зарегистрирован',
                    ]),
            ])
            ->actions([
                Tables\Actions\ViewAction::make(),
                static::contactedAction(),
            ])
            ->defaultSort('created_at', 'desc');
    }

    public static function contactedAction(): Tables\Actions\Action
    {
        return static::contactedConfigurator()(Tables\Actions\Action::make('contacted'));
    }

    public static function contactedPageAction(): Actions\Action
    {
        return static::contactedConfigurator()(Actions\Action::make('contacted'));
    }

    protected static function contactedConfigurator(): \Closure
    {
        return fn (Tables\Actions\Action|Actions\Action $action) => $action
            ->label('Связались')
            ->icon('heroicon-o-phone-arrow-up-right')
            ->color('primary')
            ->visible(fn (MasterLead $record): bool => $record->status === 'new')
            ->action(function (MasterLead $record): void {
                if ($record->status !== 'new') {
                    Notification::make()
                        ->danger()
                        ->title('Заявка уже обработана')
                        ->send();

                    return;
                }

                $record->update(['status' => 'contacted']);

                // Журнал действий админа: только после успешной отметки.
                app(AdminActionLog::class)->record(AdminAccess::user(), 'lead.contacted', 'lead', $record->id, [
                    'status' => 'contacted',
                ]);

                Notification::make()
                    ->success()
                    ->title('Отмечено: связались с мастером')
                    ->send();
            });
    }

    public static function getPages(): array
    {
        return [
            'index' => Pages\ListMasterLeads::route('/'),
            'view' => Pages\ViewMasterLead::route('/{record}'),
        ];
    }
}
