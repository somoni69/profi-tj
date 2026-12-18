<?php

declare(strict_types=1);

namespace App\Filament\Resources;

use App\Enums\AdminRole;
use App\Enums\ReportReason;
use App\Enums\ReportStatus;
use App\Filament\Resources\ReportResource\Pages;
use App\Filament\Support\AdminAccess;
use App\Filament\Support\Concerns\RequiresAdminRole;
use App\Modules\Auth\Models\User;
use App\Modules\Orders\Models\Order;
use App\Modules\Reviews\Models\Report;
use App\Modules\Reviews\Models\Review;
use App\Support\Admin\AdminActionLog;
use Filament\Actions;
use Filament\Infolists;
use Filament\Infolists\Infolist;
use Filament\Notifications\Notification;
use Filament\Resources\Resource;
use Filament\Tables;
use Filament\Tables\Table;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Support\Facades\Auth;

/**
 * UGC-жалобы (Guideline 1.2): reportable morph user|order|review.
 * Решения: resolve (удовлетворить) / dismiss (отклонить), resolved_by = админ.
 */
class ReportResource extends Resource
{
    use RequiresAdminRole;

    protected static ?string $model = Report::class;

    protected static ?string $navigationIcon = 'heroicon-o-shield-exclamation';

    protected static ?string $navigationGroup = 'Модерация';

    protected static ?string $navigationLabel = 'Жалобы';

    protected static ?string $modelLabel = 'жалоба';

    protected static ?string $pluralModelLabel = 'Жалобы';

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
     * Очередь модерации доступна админу и модератору (роль M15).
     * Сами решения (satisfy/dismiss) — только админу: модератор смотрит.
     */
    protected static function requiredAdminRole(): AdminRole
    {
        return AdminRole::Moderator;
    }

    public static function getNavigationBadge(): ?string
    {
        $pending = Report::query()->where('status', ReportStatus::Pending)->count();

        return $pending > 0 ? (string) $pending : null;
    }

    public static function getNavigationBadgeColor(): ?string
    {
        return 'danger';
    }

    public static function infolist(Infolist $infolist): Infolist
    {
        return $infolist->schema([
            Infolists\Components\Section::make('Жалоба')->schema([
                Infolists\Components\TextEntry::make('reporter.name')->label('Заявитель')->placeholder('Гость'),
                Infolists\Components\TextEntry::make('reporter.phone')
                    ->label('Телефон')
                    ->copyable()
                    ->visible(fn (): bool => AdminAccess::isAdmin()),
                Infolists\Components\TextEntry::make('reportable_type')
                    ->label('Объект')
                    ->badge()
                    ->formatStateUsing(fn (string $state): string => self::reportableLabel($state)),
                Infolists\Components\TextEntry::make('reportable_id')->label('ID объекта')->copyable(),
                Infolists\Components\TextEntry::make('reportable')
                    ->label('Содержимое')
                    ->formatStateUsing(fn ($state, Report $record): string => self::reportableSummary($record))
                    ->columnSpanFull(),
                Infolists\Components\TextEntry::make('reason')
                    ->label('Причина')
                    ->badge()
                    ->color('warning')
                    ->formatStateUsing(fn (ReportReason $state): string => self::reasonLabel($state)),
                Infolists\Components\TextEntry::make('status')
                    ->label('Статус')
                    ->badge()
                    ->formatStateUsing(fn (ReportStatus $state): string => match ($state) {
                        ReportStatus::Pending => 'Открыта',
                        ReportStatus::Resolved => 'Удовлетворена',
                        ReportStatus::Dismissed => 'Отклонена',
                    })
                    ->color(fn (ReportStatus $state): string => match ($state) {
                        ReportStatus::Pending => 'warning',
                        ReportStatus::Resolved => 'success',
                        ReportStatus::Dismissed => 'gray',
                    }),
                Infolists\Components\TextEntry::make('comment')->label('Комментарий')->placeholder('—')->columnSpanFull(),
                Infolists\Components\TextEntry::make('resolver.name')->label('Модератор')->placeholder('—'),
                Infolists\Components\TextEntry::make('created_at')->label('Подана')->dateTime('d.m.Y H:i'),
            ])->columns(2),
        ]);
    }

    public static function table(Table $table): Table
    {
        return $table
            ->columns([
                Tables\Columns\TextColumn::make('created_at')
                    ->label('Подана')
                    ->dateTime('d.m.Y H:i')
                    ->sortable(),
                Tables\Columns\TextColumn::make('reporter.name')
                    ->label('Заявитель')
                    ->placeholder('Гость')
                    ->searchable(),
                Tables\Columns\TextColumn::make('reportable_type')
                    ->label('Объект')
                    ->badge()
                    ->formatStateUsing(fn (string $state): string => self::reportableLabel($state)),
                Tables\Columns\TextColumn::make('reason')
                    ->label('Причина')
                    ->badge()
                    ->color('warning')
                    ->formatStateUsing(fn (ReportReason $state): string => self::reasonLabel($state)),
                Tables\Columns\TextColumn::make('comment')
                    ->label('Комментарий')
                    ->limit(40)
                    ->placeholder('—')
                    ->toggleable(),
                Tables\Columns\TextColumn::make('status')
                    ->label('Статус')
                    ->badge()
                    ->formatStateUsing(fn (ReportStatus $state): string => match ($state) {
                        ReportStatus::Pending => 'Открыта',
                        ReportStatus::Resolved => 'Удовлетворена',
                        ReportStatus::Dismissed => 'Отклонена',
                    })
                    ->color(fn (ReportStatus $state): string => match ($state) {
                        ReportStatus::Pending => 'warning',
                        ReportStatus::Resolved => 'success',
                        ReportStatus::Dismissed => 'gray',
                    }),
                Tables\Columns\TextColumn::make('resolver.name')
                    ->label('Модератор')
                    ->placeholder('—')
                    ->toggleable(isToggledHiddenByDefault: true),
            ])
            ->filters([
                Tables\Filters\SelectFilter::make('status')
                    ->label('Статус')
                    ->options([
                        ReportStatus::Pending->value => 'Открыта',
                        ReportStatus::Resolved->value => 'Удовлетворена',
                        ReportStatus::Dismissed->value => 'Отклонена',
                    ]),
                Tables\Filters\SelectFilter::make('reason')
                    ->label('Причина')
                    ->options(collect(ReportReason::cases())
                        ->mapWithKeys(fn (ReportReason $r): array => [$r->value => self::reasonLabel($r)])
                        ->all()),
                Tables\Filters\SelectFilter::make('reportable_type')
                    ->label('Тип объекта')
                    ->options([
                        'user' => 'Пользователь',
                        'order' => 'Заказ',
                        'review' => 'Отзыв',
                    ]),
            ])
            ->actions([
                Tables\Actions\ViewAction::make(),
                static::resolveAction(),
                static::dismissAction(),
            ])
            ->defaultSort('created_at', 'desc');
    }

    public static function resolveAction(): Tables\Actions\Action
    {
        return static::resolveConfigurator()(Tables\Actions\Action::make('resolve'));
    }

    public static function resolvePageAction(): Actions\Action
    {
        return static::resolveConfigurator()(Actions\Action::make('resolve'));
    }

    /**
     * Видимость ограничена ролью (M15): решение по жалобе — только админ,
     * модератор видит очередь жалоб только на просмотр. Повторное решение
     * по обработанной жалобе запрещено guard'ом в decide() с danger-notify.
     */
    protected static function resolveConfigurator(): \Closure
    {
        return fn (Tables\Actions\Action|Actions\Action $action) => $action
            ->label('Удовлетворить')
            ->icon('heroicon-o-check-circle')
            ->color('success')
            ->visible(fn (): bool => AdminAccess::isAdmin())
            ->requiresConfirmation()
            ->modalHeading('Удовлетворить жалобу?')
            ->action(fn (Report $record) => static::decide($record, ReportStatus::Resolved));
    }

    public static function dismissAction(): Tables\Actions\Action
    {
        return static::dismissConfigurator()(Tables\Actions\Action::make('dismiss'));
    }

    public static function dismissPageAction(): Actions\Action
    {
        return static::dismissConfigurator()(Actions\Action::make('dismiss'));
    }

    protected static function dismissConfigurator(): \Closure
    {
        return fn (Tables\Actions\Action|Actions\Action $action) => $action
            ->label('Отклонить')
            ->icon('heroicon-o-x-circle')
            ->color('gray')
            ->visible(fn (): bool => AdminAccess::isAdmin())
            ->action(fn (Report $record) => static::decide($record, ReportStatus::Dismissed));
    }

    protected static function decide(Report $record, ReportStatus $status): void
    {
        if (! AdminAccess::isAdmin()) {
            Notification::make()
                ->danger()
                ->title('Недостаточно прав')
                ->body('Решать жалобы может только администратор.')
                ->send();

            return;
        }

        if ($record->status !== ReportStatus::Pending) {
            Notification::make()
                ->danger()
                ->title('Жалоба уже обработана')
                ->body('Повторное решение запрещено.')
                ->send();

            return;
        }

        $record->update([
            'status' => $status,
            'resolved_by' => Auth::id(),
        ]);

        // Журнал действий админа: только после успешного решения.
        app(AdminActionLog::class)->record(
            AdminAccess::user(),
            $status === ReportStatus::Resolved ? 'report.resolve' : 'report.dismiss',
            'report',
            $record->id,
            ['status' => $status->value],
        );

        Notification::make()
            ->success()
            ->title($status === ReportStatus::Resolved ? 'Жалоба удовлетворена' : 'Жалоба отклонена')
            ->send();
    }

    public static function reasonLabel(ReportReason $reason): string
    {
        return match ($reason) {
            ReportReason::Spam => 'Спам',
            ReportReason::Fraud => 'Мошенничество',
            ReportReason::Abuse => 'Оскорбления',
            ReportReason::Other => 'Другое',
        };
    }

    public static function reportableLabel(string $type): string
    {
        return match ($type) {
            'user' => 'Пользователь',
            'order' => 'Заказ',
            'review' => 'Отзыв',
            default => $type,
        };
    }

    protected static function reportableSummary(Report $report): string
    {
        $target = $report->reportable;

        return match (true) {
            $target instanceof User => AdminAccess::isAdmin()
                ? trim($target->name.' · '.$target->phone)
                : ($target->name ?: 'Пользователь'),
            $target instanceof Order => $target->title,
            $target instanceof Review => 'Оценка '.$target->rating.'/5'.($target->comment ? ': '.$target->comment : ''),
            default => 'Объект удалён',
        };
    }

    public static function getPages(): array
    {
        return [
            'index' => Pages\ListReports::route('/'),
            'view' => Pages\ViewReport::route('/{record}'),
        ];
    }
}
