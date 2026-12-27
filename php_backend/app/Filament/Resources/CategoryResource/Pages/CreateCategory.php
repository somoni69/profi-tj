<?php

declare(strict_types=1);

namespace App\Filament\Resources\CategoryResource\Pages;

use App\Filament\Resources\CategoryResource;
use App\Filament\Support\AdminAccess;
use App\Modules\Catalog\Models\Category;
use App\Support\Admin\AdminActionLog;
use Filament\Resources\Pages\CreateRecord;

class CreateCategory extends CreateRecord
{
    protected static string $resource = CategoryResource::class;

    protected function afterCreate(): void
    {
        /** @var Category $category */
        $category = $this->getRecord();

        app(AdminActionLog::class)->record(AdminAccess::user(), 'category.create', 'category', $category->id, [
            'name_ru' => $category->name_ru,
        ]);
    }
}
