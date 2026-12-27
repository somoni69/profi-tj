<?php

declare(strict_types=1);

namespace App\Filament\Resources\CategoryResource\Pages;

use App\Filament\Resources\CategoryResource;
use App\Filament\Support\AdminAccess;
use App\Modules\Catalog\Models\Category;
use App\Support\Admin\AdminActionLog;
use Filament\Actions;
use Filament\Resources\Pages\EditRecord;

class EditCategory extends EditRecord
{
    protected static string $resource = CategoryResource::class;

    private const LOGGED_FIELDS = [
        'parent_id',
        'name_ru',
        'name_tg',
        'slug',
        'lead_price_tjs',
        'contact_open_price_tjs',
        'sort_order',
        'is_active',
        'icon_svg',
    ];

    /** @var array<string, mixed> */
    private array $before = [];

    protected function beforeSave(): void
    {
        $this->before = $this->getRecord()->only(self::LOGGED_FIELDS);
    }

    /**
     * В журнал — только изменённые поля, «было → стало». SVG и родителя
     * показываем фактом: сам текст или UUID оператору ничего не скажет.
     */
    protected function afterSave(): void
    {
        /** @var Category $category */
        $category = $this->getRecord();
        $meta = [];

        foreach ($category->only(self::LOGGED_FIELDS) as $field => $value) {
            $old = $this->before[$field] ?? null;

            if ($old === $value) {
                continue;
            }

            $meta[$field] = match ($field) {
                'icon_svg', 'parent_id' => true,
                'is_active' => ($old ? 'да' : 'нет').' → '.($value ? 'да' : 'нет'),
                default => $old.' → '.$value,
            };
        }

        if ($meta === []) {
            return;
        }

        app(AdminActionLog::class)->record(AdminAccess::user(), 'category.update', 'category', $category->id, $meta);
    }

    protected function getHeaderActions(): array
    {
        return [
            CategoryResource::configureDelete(Actions\DeleteAction::make()),
        ];
    }
}
