<?php

declare(strict_types=1);

namespace App\Filament\Resources;

use App\Enums\AdminRole;
use App\Enums\UserRole;
use App\Enums\UserStatus;
use App\Filament\Resources\UserResource\Pages;
use App\Filament\Support\AdminAccess;
use App\Filament\Support\Concerns\RequiresAdminRole;
use App\Modules\Auth\Models\User;
use App\Support\Admin\AdminActionLog;
use Filament\Forms;
use Filament\Forms\Form;
use Filament\Infolists;
use Filament\Infolists\Infolist;
use Filament\Notifications\Notification;
use Filament\Resources\Resource;
use Filament\Tables;
use Filament\Tables\Table;
use Illuminate\Database\Eloquent\Model;

/**
 * Пользователи. Физическое удаление запрещено (только блокировка);
 * редактируются лишь name/city — остальное меняется бизнес-процессами.
 */
class UserResource extends Resource
{
    use RequiresAdminRole;

    protected static ?string $model = User::class;

    protected static ?string $navigationIcon = 'heroicon-o-users';

    protected static ?string $navigationGroup = 'Пользователи';

    protected static ?string $navigationLabel = 'Пользователи';

    protected static ?string $modelLabel = 'пользователь';

    protected static ?string $pluralModelLabel = 'Пользователи';

    protected static ?int $navigationSort = 1;

    protected static ?string $recordTitleAttribute = 'name';

    public static function canCreate(): bool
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
     * Пользователи — только админ (роль M15): модератор к анкетам и
     * блокировкам доступа не имеет.
     */
    protected static function requiredAdminRole(): AdminRole
    {
        return AdminRole::Admin;
    }

    public static function form(Form $form): Form
    {
        return $form->schema([
            Forms\Components\Section::make('Профиль')->schema([
                Forms\Components\TextInput::make('name')
                    ->label('Имя')
                    ->required()
                    ->maxLength(120),
                Forms\Components\Select::make('city_id')
                    ->label('Город')
                    ->relationship('city', 'name_ru')
                    ->searchable()
                    ->preload(),
            ])->columns(2),
        ]);
    }

    public static function infolist(Infolist $infolist): Infolist
    {
        return $infolist->schema([
            Infolists\Components\Section::make('Пользователь')->schema([
                Infolists\Components\TextEntry::make('phone')->label('Телефон')->copyable(),
                Infolists\Components\TextEntry::make('name')->label('Имя'),
                Infolists\Components\TextEntry::make('city.name_ru')->label('Город')->placeholder('—'),
                Infolists\Components\TextEntry::make('active_role')
                    ->label('Роль')
                    ->badge()
                    ->formatStateUsing(fn (UserRole $state): string => $state === UserRole::Specialist ? 'Мастер' : 'Заказчик')
                    ->color(fn (UserRole $state): string => $state === UserRole::Specialist ? 'primary' : 'gray'),
                Infolists\Components\TextEntry::make('status')
                    ->label('Статус')
                    ->badge()
                    ->formatStateUsing(fn (UserStatus $state): string => match ($state) {
                        UserStatus::Active => 'Активен',
                        UserStatus::Blocked => 'Заблокирован',
                        UserStatus::Deleted => 'Удалён',
                    })
                    ->color(fn (UserStatus $state): string => match ($state) {
                        UserStatus::Active => 'success',
                        UserStatus::Blocked => 'danger',
                        UserStatus::Deleted => 'gray',
                    }),
                Infolists\Components\IconEntry::make('is_specialist_activated')->label('Мастер активирован')->boolean(),
                Infolists\Components\IconEntry::make('specialistProfile.is_verified_passport')->label('Проверено')->boolean(),
                Infolists\Components\TextEntry::make('specialistProfile.instagram_username')->label('Instagram')->placeholder('—')->copyable(),
                Infolists\Components\TextEntry::make('specialistProfile.telegram_username')->label('Telegram')->placeholder('—')->copyable(),
                Infolists\Components\IconEntry::make('is_admin')->label('Админ')->boolean(),
                Infolists\Components\TextEntry::make('locale')->label('Локаль'),
                Infolists\Components\TextEntry::make('created_at')->label('Регистрация')->dateTime('d.m.Y H:i'),
            ])->columns(2),
        ]);
    }

    public static function table(Table $table): Table
    {
        return $table
            ->columns([
                Tables\Columns\TextColumn::make('phone')
                    ->label('Телефон')
                    ->searchable()
                    ->sortable()
                    ->copyable(),
                Tables\Columns\TextColumn::make('name')
                    ->label('Имя')
                    ->searchable()
                    ->sortable(),
                Tables\Columns\TextColumn::make('city.name_ru')
                    ->label('Город')
                    ->placeholder('—'),
                Tables\Columns\TextColumn::make('active_role')
                    ->label('Роль')
                    ->badge()
                    ->formatStateUsing(fn (UserRole $state): string => $state === UserRole::Specialist ? 'Мастер' : 'Заказчик')
                    ->color(fn (UserRole $state): string => $state === UserRole::Specialist ? 'primary' : 'gray'),
                Tables\Columns\TextColumn::make('status')
                    ->label('Статус')
                    ->badge()
                    ->formatStateUsing(fn (UserStatus $state): string => match ($state) {
                        UserStatus::Active => 'Активен',
                        UserStatus::Blocked => 'Заблокирован',
                        UserStatus::Deleted => 'Удалён',
                    })
                    ->color(fn (UserStatus $state): string => match ($state) {
                        UserStatus::Active => 'success',
                        UserStatus::Blocked => 'danger',
                        UserStatus::Deleted => 'gray',
                    }),
                Tables\Columns\IconColumn::make('is_specialist_activated')
                    ->label('Мастер')
                    ->boolean(),
                Tables\Columns\IconColumn::make('is_admin')
                    ->label('Админ')
                    ->boolean(),
                Tables\Columns\TextColumn::make('locale')
                    ->label('Локаль')
                    ->toggleable(isToggledHiddenByDefault: true),
            ])
            ->filters([
                Tables\Filters\SelectFilter::make('active_role')
                    ->label('Роль')
                    ->options([
                        UserRole::Client->value => 'Заказчик',
                        UserRole::Specialist->value => 'Мастер',
                    ]),
                Tables\Filters\SelectFilter::make('status')
                    ->label('Статус')
                    ->options([
                        UserStatus::Active->value => 'Активен',
                        UserStatus::Blocked->value => 'Заблокирован',
                        UserStatus::Deleted->value => 'Удалён',
                    ]),
            ])
            ->actions([
                Tables\Actions\ViewAction::make(),
                Tables\Actions\EditAction::make(),
                static::blockAction(),
                static::unblockAction(),
            ])
            ->defaultSort('created_at', 'desc');
    }

    /**
     * То же правило, что в JSON-деске (guardMutableUser): операторов
     * админки, включая самого себя, отсюда не блокируют.
     */
    protected static function canBlock(User $record): bool
    {
        return $record->status === UserStatus::Active
            && $record->role?->canAccessPanel() !== true
            && ! $record->is(AdminAccess::user());
    }

    public static function blockAction(): Tables\Actions\Action
    {
        return Tables\Actions\Action::make('block')
            ->label('Заблокировать')
            ->icon('heroicon-o-lock-closed')
            ->color('danger')
            ->requiresConfirmation()
            ->modalHeading('Заблокировать пользователя?')
            ->modalDescription('Пользователь потеряет доступ к приложению и админке.')
            ->visible(fn (User $record): bool => static::canBlock($record))
            ->action(function (User $record): void {
                if (! static::canBlock($record)) {
                    Notification::make()
                        ->danger()
                        ->title('Этого пользователя нельзя заблокировать')
                        ->body('Оператора админки и самого себя блокировать нельзя.')
                        ->send();

                    return;
                }

                $from = $record->status?->value ?? UserStatus::Active->value;

                $record->update(['status' => UserStatus::Blocked]);
                $record->tokens()->delete();

                // Журнал действий админа: пишем только после успешного
                // изменения (иначе в журнале будут записи о неудачах).
                app(AdminActionLog::class)->record(AdminAccess::user(), 'user.block', 'user', $record->id, [
                    'from' => $from,
                    'to' => UserStatus::Blocked->value,
                ]);

                Notification::make()
                    ->success()
                    ->title('Пользователь заблокирован')
                    ->send();
            });
    }

    public static function unblockAction(): Tables\Actions\Action
    {
        return Tables\Actions\Action::make('unblock')
            ->label('Разблокировать')
            ->icon('heroicon-o-lock-open')
            ->color('success')
            ->visible(fn (User $record): bool => $record->status === UserStatus::Blocked)
            ->action(function (User $record): void {
                $from = $record->status?->value ?? UserStatus::Blocked->value;

                $record->update(['status' => UserStatus::Active]);

                app(AdminActionLog::class)->record(AdminAccess::user(), 'user.unblock', 'user', $record->id, [
                    'from' => $from,
                    'to' => UserStatus::Active->value,
                ]);

                Notification::make()
                    ->success()
                    ->title('Пользователь разблокирован')
                    ->send();
            });
    }

    public static function getPages(): array
    {
        return [
            'index' => Pages\ListUsers::route('/'),
            'view' => Pages\ViewUser::route('/{record}'),
            'edit' => Pages\EditUser::route('/{record}/edit'),
        ];
    }
}
