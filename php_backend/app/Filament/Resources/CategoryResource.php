<?php

declare(strict_types=1);

namespace App\Filament\Resources;

use App\Enums\AdminRole;
use App\Filament\Resources\CategoryResource\Pages;
use App\Filament\Support\AdminAccess;
use App\Filament\Support\Concerns\RequiresAdminRole;
use App\Modules\Catalog\Models\Category;
use App\Modules\Orders\Models\Order;
use App\Support\Admin\AdminActionLog;
use Filament\Actions;
use Filament\Forms;
use Filament\Forms\Form;
use Filament\Notifications\Notification;
use Filament\Resources\Resource;
use Filament\Tables;
use Filament\Tables\Table;

class CategoryResource extends Resource
{
    use RequiresAdminRole;

    protected static ?string $model = Category::class;

    /**
     * Каталог — только админ (роль M15).
     */
    protected static function requiredAdminRole(): AdminRole
    {
        return AdminRole::Admin;
    }

    protected static ?string $navigationIcon = 'heroicon-o-squares-2x2';

    protected static ?string $navigationGroup = 'Каталог';

    protected static ?string $navigationLabel = 'Категории';

    protected static ?string $modelLabel = 'категория';

    protected static ?string $pluralModelLabel = 'Категории';

    protected static ?int $navigationSort = 1;

    protected static ?string $recordTitleAttribute = 'name_ru';

    public static function form(Form $form): Form
    {
        return $form->schema([
            Forms\Components\Section::make('Категория')->schema([
                Forms\Components\Select::make('parent_id')
                    ->label('Родительская категория')
                    ->relationship('parent', 'name_ru')
                    ->searchable()
                    ->preload()
                    ->placeholder('Корневая категория'),
                Forms\Components\TextInput::make('name_ru')
                    ->label('Название (RU)')
                    ->required()
                    ->maxLength(150),
                Forms\Components\TextInput::make('name_tg')
                    ->label('Название (TJ)')
                    ->required()
                    ->maxLength(150),
                Forms\Components\TextInput::make('slug')
                    ->label('Slug (SEO)')
                    ->required()
                    ->maxLength(120)
                    ->unique(ignoreRecord: true)
                    ->helperText('Для SEO-URL на Next.js, например santekhniki.'),
                Forms\Components\TextInput::make('lead_price_tjs')
                    ->label('Стоимость отклика')
                    ->numeric()
                    ->minValue(0)
                    ->maxValue(10)
                    ->required()
                    ->default('5.00')
                    ->suffix('TJS')
                    ->helperText('Подкатегории: 3–10 сомони (ROADMAP, аудит M17); корневые: 0.'),
                Forms\Components\TextInput::make('contact_open_price_tjs')
                    ->label('Открытие контакта')
                    ->numeric()
                    // Нулевая цена у подкатегории ломала открытие контакта (аудит H1):
                    // WalletService::debit() бросал RuntimeException → 500.
                    // У корневой категории (parent_id = null) 0 допустим — она не продаётся.
                    ->minValue(fn (Forms\Get $get): float => filled($get('parent_id')) ? 0.01 : 0)
                    ->maxValue(15)
                    ->required()
                    ->default('10.00')
                    ->suffix('TJS')
                    ->helperText('Подкатегории: больше 0 сомони; корневые: 0.'),
                Forms\Components\TextInput::make('sort_order')
                    ->label('Порядок сортировки')
                    ->numeric()
                    ->integer()
                    ->default(0)
                    ->required(),
                Forms\Components\Toggle::make('is_active')
                    ->label('Активна')
                    ->default(true),
                Forms\Components\Textarea::make('icon_svg')
                    ->label('Иконка (SVG)')
                    ->rows(3)
                    ->columnSpanFull(),
            ])->columns(2),
        ]);
    }

    public static function table(Table $table): Table
    {
        return $table
            ->columns([
                Tables\Columns\TextColumn::make('name_ru')
                    ->label('Название (RU)')
                    ->searchable()
                    ->sortable(),
                Tables\Columns\TextColumn::make('name_tg')
                    ->label('Название (TJ)')
                    ->searchable()
                    ->toggleable(),
                Tables\Columns\TextColumn::make('slug')
                    ->searchable()
                    ->toggleable(),
                Tables\Columns\TextColumn::make('parent.name_ru')
                    ->label('Родитель')
                    ->placeholder('— корень —')
                    ->sortable(),
                Tables\Columns\TextColumn::make('lead_price_tjs')
                    ->label('Отклик')
                    ->suffix(' TJS')
                    ->sortable(),
                Tables\Columns\TextColumn::make('contact_open_price_tjs')
                    ->label('Контакт')
                    ->suffix(' TJS')
                    ->toggleable(),
                Tables\Columns\TextColumn::make('sort_order')
                    ->label('Порядок')
                    ->sortable(),
                Tables\Columns\IconColumn::make('is_active')
                    ->label('Активна')
                    ->boolean(),
            ])
            ->filters([
                Tables\Filters\SelectFilter::make('parent_id')
                    ->label('Родитель')
                    ->relationship('parent', 'name_ru')
                    ->searchable()
                    ->preload(),
                Tables\Filters\TernaryFilter::make('is_active')
                    ->label('Активность'),
            ])
            ->actions([
                // Правка открывается отдельной страницей, журнал пишет EditCategory.
                Tables\Actions\EditAction::make(),
                static::toggleAction(),
                static::configureDelete(Tables\Actions\DeleteAction::make()),
            ])
            ->defaultSort('sort_order');
    }

    /**
     * Удаление из таблицы и со страницы правки: одни и те же запреты и журнал.
     */
    public static function configureDelete(
        Tables\Actions\DeleteAction|Actions\DeleteAction $action,
    ): Tables\Actions\DeleteAction|Actions\DeleteAction {
        return $action
            ->visible(fn (Category $record): bool => $record->children()->doesntExist())
            ->modalDescription('Категории с подкатегориями удалить нельзя — сначала перенесите детей.')
            ->before(function (Category $record, $action): void {
                // orders.category_id без каскада: удаление упало бы с ошибкой 500.
                if (Order::query()->where('category_id', $record->id)->doesntExist()) {
                    return;
                }

                Notification::make()
                    ->danger()
                    ->title('Категорию нельзя удалить')
                    ->body('В ней есть заказы. Выключите её, чтобы скрыть из каталога.')
                    ->send();

                $action->cancel();
            })
            ->after(function (Category $record): void {
                if ($record->exists) {
                    return;
                }

                app(AdminActionLog::class)->record(AdminAccess::user(), 'category.delete', 'category', $record->id, [
                    'name_ru' => $record->name_ru,
                ]);
            });
    }

    /**
     * Вкл/выкл категории — аналог PATCH /admin/categories/{id} в JSON-деске.
     */
    public static function toggleAction(): Tables\Actions\Action
    {
        return Tables\Actions\Action::make('toggle')
            ->label('Включить/выключить')
            ->icon('heroicon-o-power')
            ->color('warning')
            ->requiresConfirmation()
            ->modalHeading('Изменить активность категории?')
            ->modalDescription('Скрытая категория не показывается в каталоге и не принимает новые заказы.')
            ->action(function (Category $record): void {
                $active = ! $record->is_active;

                $record->update(['is_active' => $active]);

                app(AdminActionLog::class)->record(AdminAccess::user(), 'category.toggle', 'category', $record->id, [
                    'active' => $active,
                ]);

                Notification::make()
                    ->success()
                    ->title($active ? 'Категория включена' : 'Категория выключена')
                    ->send();
            });
    }

    public static function getPages(): array
    {
        return [
            'index' => Pages\ListCategories::route('/'),
            'create' => Pages\CreateCategory::route('/create'),
            'edit' => Pages\EditCategory::route('/{record}/edit'),
        ];
    }
}
