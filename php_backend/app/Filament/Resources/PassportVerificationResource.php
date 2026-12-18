<?php

declare(strict_types=1);

namespace App\Filament\Resources;

use App\Enums\AdminRole;
use App\Enums\VerificationStatus;
use App\Filament\Resources\PassportVerificationResource\Pages;
use App\Filament\Support\AdminAccess;
use App\Filament\Support\Concerns\RequiresAdminRole;
use App\Filament\Support\KycPhoto;
use App\Filament\Support\PassportDecision;
use App\Modules\Verification\Models\PassportVerification;
use App\Support\Admin\AdminActionLog;
use Filament\Actions;
use Filament\Forms;
use Filament\Infolists;
use Filament\Infolists\Infolist;
use Filament\Notifications\Notification;
use Filament\Resources\Resource;
use Filament\Tables;
use Filament\Tables\Table;
use Illuminate\Database\Eloquent\Model;

/**
 * KYC-модерация паспортов (главный ресурс админки).
 *
 * Фото — только из private_kyc через temporaryUrl(+5 min) с guard для
 * local/testing (см. KycPhoto). Одобрить/Отклонить — PassportDecision:
 * повторное решение по обработанной заявке запрещено (notify).
 */
class PassportVerificationResource extends Resource
{
    use RequiresAdminRole;

    protected static ?string $model = PassportVerification::class;

    protected static ?string $navigationIcon = 'heroicon-o-identification';

    protected static ?string $navigationGroup = 'Верификация';

    protected static ?string $navigationLabel = 'KYC-заявки';

    protected static ?string $modelLabel = 'KYC-заявка';

    protected static ?string $pluralModelLabel = 'KYC-заявки';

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
     * KYC — только админ (роль M15): фото паспорта и телефоны мастеров
     * модератору не показываем.
     */
    protected static function requiredAdminRole(): AdminRole
    {
        return AdminRole::Admin;
    }

    public static function getNavigationBadge(): ?string
    {
        $pending = PassportVerification::query()
            ->where('status', VerificationStatus::Pending)
            ->count();

        return $pending > 0 ? (string) $pending : null;
    }

    public static function getNavigationBadgeColor(): ?string
    {
        return 'warning';
    }

    public static function infolist(Infolist $infolist): Infolist
    {
        return $infolist->schema([
            Infolists\Components\Section::make('Заявка')->schema([
                Infolists\Components\TextEntry::make('user.name')->label('Мастер'),
                Infolists\Components\TextEntry::make('user.phone')->label('Телефон')->copyable(),
                Infolists\Components\TextEntry::make('status')
                    ->label('Статус')
                    ->badge()
                    ->formatStateUsing(fn (VerificationStatus $state): string => match ($state) {
                        VerificationStatus::Pending => 'На проверке',
                        VerificationStatus::Approved => 'Одобрена',
                        VerificationStatus::Rejected => 'Отклонена',
                    })
                    ->color(fn (VerificationStatus $state): string => match ($state) {
                        VerificationStatus::Pending => 'warning',
                        VerificationStatus::Approved => 'success',
                        VerificationStatus::Rejected => 'danger',
                    }),
                Infolists\Components\TextEntry::make('created_at')->label('Подана')->dateTime('d.m.Y H:i'),
                Infolists\Components\TextEntry::make('reviewer.name')->label('Проверил')->placeholder('—'),
                Infolists\Components\TextEntry::make('reviewed_at')->label('Решение')->dateTime('d.m.Y H:i')->placeholder('—'),
                Infolists\Components\TextEntry::make('rejection_reason')
                    ->label('Причина отклонения')
                    ->placeholder('—')
                    ->columnSpanFull(),
            ])->columns(2),
            Infolists\Components\Section::make('Фото паспорта (private_kyc, ссылка живёт 5 минут)')->schema([
                Infolists\Components\TextEntry::make('passport_front_s3_key')
                    ->label('Паспорт (лицевая сторона)')
                    ->formatStateUsing(fn (?string $state) => KycPhoto::html($state, 'Паспорт')),
                Infolists\Components\TextEntry::make('passport_selfie_s3_key')
                    ->label('Селфи с паспортом')
                    ->formatStateUsing(fn (?string $state) => KycPhoto::html($state, 'Селфи с паспортом')),
            ])->columns(2),
        ]);
    }

    public static function table(Table $table): Table
    {
        return $table
            ->columns([
                Tables\Columns\TextColumn::make('user.name')
                    ->label('Мастер')
                    ->searchable()
                    ->sortable(),
                Tables\Columns\TextColumn::make('user.phone')
                    ->label('Телефон')
                    ->searchable(),
                Tables\Columns\TextColumn::make('status')
                    ->label('Статус')
                    ->badge()
                    ->formatStateUsing(fn (VerificationStatus $state): string => match ($state) {
                        VerificationStatus::Pending => 'На проверке',
                        VerificationStatus::Approved => 'Одобрена',
                        VerificationStatus::Rejected => 'Отклонена',
                    })
                    ->color(fn (VerificationStatus $state): string => match ($state) {
                        VerificationStatus::Pending => 'warning',
                        VerificationStatus::Approved => 'success',
                        VerificationStatus::Rejected => 'danger',
                    }),
                Tables\Columns\TextColumn::make('created_at')
                    ->label('Подана')
                    ->dateTime('d.m.Y H:i')
                    ->sortable(),
                Tables\Columns\TextColumn::make('reviewer.name')
                    ->label('Проверил')
                    ->placeholder('—')
                    ->toggleable(isToggledHiddenByDefault: true),
                Tables\Columns\TextColumn::make('reviewed_at')
                    ->label('Решение')
                    ->dateTime('d.m.Y H:i')
                    ->placeholder('—')
                    ->toggleable(isToggledHiddenByDefault: true),
            ])
            ->filters([
                Tables\Filters\SelectFilter::make('status')
                    ->label('Статус')
                    ->options([
                        VerificationStatus::Pending->value => 'На проверке',
                        VerificationStatus::Approved->value => 'Одобрена',
                        VerificationStatus::Rejected->value => 'Отклонена',
                    ])
                    ->default(VerificationStatus::Pending->value),
            ])
            ->actions([
                Tables\Actions\ViewAction::make(),
                static::approveAction(),
                static::rejectAction(),
                static::revokeAction(),
            ])
            ->defaultSort('created_at', 'desc');
    }

    public static function approveAction(): Tables\Actions\Action
    {
        return static::approveConfigurator()(Tables\Actions\Action::make('approve'));
    }

    public static function approvePageAction(): Actions\Action
    {
        return static::approveConfigurator()(Actions\Action::make('approve'));
    }

    /**
     * Общая конфигурация «Одобрить» для таблицы и страницы просмотра.
     * Видимость не ограничиваем: повторное решение по обработанной заявке
     * запрещено guard'ом в PassportDecision с danger-notify.
     */
    protected static function approveConfigurator(): \Closure
    {
        return fn (Tables\Actions\Action|Actions\Action $action) => $action
            ->label('Одобрить')
            ->icon('heroicon-o-check-badge')
            ->color('success')
            ->requiresConfirmation()
            ->modalHeading('Одобрить проверку паспорта?')
            ->modalDescription('Мастер получит бейдж «Паспорт проверен» и пуш-уведомление.')
            ->action(function (PassportVerification $record): void {
                if (PassportDecision::approve($record)) {
                    // Журнал действий админа: только после успешного решения.
                    app(AdminActionLog::class)->record(AdminAccess::user(), 'kyc.approve', 'verification', $record->id);

                    Notification::make()
                        ->success()
                        ->title('Заявка одобрена')
                        ->body('Бейдж «Паспорт проверен» выдан, пуш отправлен.')
                        ->send();
                } else {
                    Notification::make()
                        ->danger()
                        ->title('Заявка уже обработана')
                        ->body('Повторное решение по обработанной заявке запрещено.')
                        ->send();
                }
            });
    }

    public static function rejectAction(): Tables\Actions\Action
    {
        return static::rejectConfigurator()(Tables\Actions\Action::make('reject'));
    }

    public static function rejectPageAction(): Actions\Action
    {
        return static::rejectConfigurator()(Actions\Action::make('reject'));
    }

    protected static function rejectConfigurator(): \Closure
    {
        return fn (Tables\Actions\Action|Actions\Action $action) => $action
            ->label('Отклонить')
            ->icon('heroicon-o-x-circle')
            ->color('danger')
            ->modalHeading('Отклонить заявку')
            ->modalDescription('Укажите причину — она будет отправлена мастеру в пуше.')
            ->modalSubmitActionLabel('Отклонить')
            ->form([
                Forms\Components\Textarea::make('rejection_reason')
                    ->label('Причина отклонения')
                    ->required()
                    ->maxLength(1000)
                    ->rows(3),
            ])
            ->action(function (PassportVerification $record, array $data): void {
                if (PassportDecision::reject($record, $data['rejection_reason'])) {
                    // Журнал действий админа: только после успешного решения.
                    app(AdminActionLog::class)->record(AdminAccess::user(), 'kyc.reject', 'verification', $record->id, [
                        'reason' => $data['rejection_reason'],
                    ]);

                    Notification::make()
                        ->success()
                        ->title('Заявка отклонена')
                        ->body('Мастер получил пуш с причиной.')
                        ->send();
                } else {
                    Notification::make()
                        ->danger()
                        ->title('Заявка уже обработана')
                        ->body('Повторное решение по обработанной заявке запрещено.')
                        ->send();
                }
            });
    }

    public static function revokeAction(): Tables\Actions\Action
    {
        return static::revokeConfigurator()(Tables\Actions\Action::make('revoke'));
    }

    public static function revokePageAction(): Actions\Action
    {
        return static::revokeConfigurator()(Actions\Action::make('revoke'));
    }

    /**
     * Отзыв бейджа (аудит M16): виден только для одобренных заявок.
     */
    protected static function revokeConfigurator(): \Closure
    {
        return fn (Tables\Actions\Action|Actions\Action $action) => $action
            ->label('Отозвать бейдж')
            ->icon('heroicon-o-shield-exclamation')
            ->color('warning')
            ->visible(fn (PassportVerification $record): bool => $record->status === VerificationStatus::Approved)
            ->modalHeading('Отозвать бейдж «Паспорт проверен»?')
            ->modalDescription('Бейдж будет снят, мастер сможет подать заявку повторно.')
            ->modalSubmitActionLabel('Отозвать')
            ->form([
                Forms\Components\Textarea::make('rejection_reason')
                    ->label('Причина отзыва')
                    ->required()
                    ->maxLength(1000)
                    ->rows(3),
            ])
            ->action(function (PassportVerification $record, array $data): void {
                if (PassportDecision::revoke($record, $data['rejection_reason'])) {
                    // Журнал действий админа: отзыв бейджа — тоже решение по мастеру.
                    app(AdminActionLog::class)->record(AdminAccess::user(), 'kyc.revoke', 'verification', $record->id, [
                        'reason' => $data['rejection_reason'],
                    ]);

                    Notification::make()
                        ->success()
                        ->title('Бейдж отозван')
                        ->body('Мастер получил пуш с причиной и может подать заявку заново.')
                        ->send();
                } else {
                    Notification::make()
                        ->danger()
                        ->title('Заявка не в статусе «Одобрена»')
                        ->send();
                }
            });
    }

    public static function getPages(): array
    {
        return [
            'index' => Pages\ListPassportVerifications::route('/'),
            'view' => Pages\ViewPassportVerification::route('/{record}'),
        ];
    }
}
