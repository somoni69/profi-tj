<?php

declare(strict_types=1);

use App\Filament\Resources\CategoryResource\Pages\CreateCategory;
use App\Filament\Resources\CategoryResource\Pages\EditCategory;
use App\Filament\Resources\CategoryResource\Pages\ListCategories;
use App\Modules\Auth\Models\User;
use App\Modules\Catalog\Models\Category;
use App\Modules\Orders\Models\Order;
use App\Support\Admin\AdminAction;
use Livewire\Livewire;

/*
| Категории: CRUD дерева (parent_id), цены отклика/контакта, фильтры.
*/

beforeEach(function () {
    $this->actingAs(User::factory()->admin()->create());
});

it('creates a subcategory with prices', function () {
    $parent = Category::factory()->create(['name_ru' => 'Сантехника и электрика']);

    Livewire::test(CreateCategory::class)
        ->fillForm([
            'parent_id' => $parent->id,
            'name_ru' => 'Установка смесителя',
            'name_tg' => 'Насби омехтакунак',
            'slug' => 'ustanovka-smesitelya',
            'lead_price_tjs' => '5.00',
            'contact_open_price_tjs' => '10.00',
            'sort_order' => 3,
            'is_active' => true,
        ])
        ->call('create')
        ->assertHasNoFormErrors();

    $category = Category::query()->where('slug', 'ustanovka-smesitelya')->first();

    expect($category)->not->toBeNull()
        ->and($category->parent_id)->toBe($parent->id)
        ->and($category->name_tg)->toBe('Насби омехтакунак')
        ->and($category->lead_price_tjs)->toBe('5.00')
        ->and($category->is_active)->toBeTrue();
});

it('requires a unique slug', function () {
    Category::factory()->create(['slug' => 'zanyatyj-slug']);

    Livewire::test(CreateCategory::class)
        ->fillForm([
            'name_ru' => 'Дубль',
            'name_tg' => 'Дубль',
            'slug' => 'zanyatyj-slug',
            'lead_price_tjs' => '5.00',
            'contact_open_price_tjs' => '10.00',
        ])
        ->call('create')
        ->assertHasFormErrors(['slug']);
});

it('edits category prices and activity', function () {
    $category = Category::factory()->create(['lead_price_tjs' => '5.00', 'is_active' => true]);

    Livewire::test(EditCategory::class, ['record' => $category->id])
        ->fillForm(['lead_price_tjs' => '7.00', 'is_active' => false])
        ->call('save')
        ->assertHasNoFormErrors();

    $fresh = $category->fresh();

    expect($fresh->lead_price_tjs)->toBe('7.00')
        ->and($fresh->is_active)->toBeFalse();
});

it('filters categories by parent and activity', function () {
    $parent = Category::factory()->create();
    $activeChild = Category::factory()->create(['parent_id' => $parent->id, 'is_active' => true]);
    $inactiveChild = Category::factory()->create(['parent_id' => $parent->id, 'is_active' => false]);
    $root = Category::factory()->create(['parent_id' => null]);

    Livewire::test(ListCategories::class)
        ->filterTable('parent_id', $parent->id)
        ->filterTable('is_active', true)
        ->assertCanSeeTableRecords([$activeChild])
        ->assertCanNotSeeTableRecords([$inactiveChild, $root]);
});

it('hides delete for categories with children', function () {
    $parent = Category::factory()->create();
    Category::factory()->create(['parent_id' => $parent->id]);
    $leaf = Category::factory()->create();

    Livewire::test(ListCategories::class)
        ->assertTableActionHidden('delete', $parent)
        ->assertTableActionVisible('delete', $leaf);
});

it('hides delete on the edit page of a category with children', function () {
    $parent = Category::factory()->create();
    Category::factory()->create(['parent_id' => $parent->id]);

    Livewire::test(EditCategory::class, ['record' => $parent->id])
        ->assertActionHidden('delete');
});

it('refuses to delete a category with orders', function () {
    $category = Category::factory()->create();
    Order::factory()->create(['category_id' => $category->id]);

    Livewire::test(ListCategories::class)
        ->callTableAction('delete', $category)
        ->assertNotified('Категорию нельзя удалить');

    expect($category->fresh())->not->toBeNull()
        ->and(AdminAction::query()->count())->toBe(0);
});

it('journals category creation, changes and deletion', function () {
    Livewire::test(CreateCategory::class)
        ->fillForm([
            'name_ru' => 'Новая',
            'name_tg' => 'Нав',
            'slug' => 'novaya',
            'lead_price_tjs' => '5.00',
            'contact_open_price_tjs' => '10.00',
        ])
        ->call('create')
        ->assertHasNoFormErrors();

    $category = Category::query()->where('slug', 'novaya')->sole();

    Livewire::test(EditCategory::class, ['record' => $category->id])
        ->fillForm(['lead_price_tjs' => '7.00', 'is_active' => false])
        ->call('save')
        ->assertHasNoFormErrors();

    Livewire::test(ListCategories::class)->callTableAction('delete', $category);

    $rows = AdminAction::query()->where('target_id', $category->id)->get()->keyBy('action');

    expect($rows->keys()->sort()->values()->all())->toBe(['category.create', 'category.delete', 'category.update'])
        ->and($rows['category.update']->meta)->toEqual(['lead_price_tjs' => '5.00 → 7.00', 'is_active' => 'да → нет'])
        ->and($rows['category.delete']->meta)->toBe(['name_ru' => 'Новая']);
});
