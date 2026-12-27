<?php

declare(strict_types=1);

use App\Enums\UserStatus;
use App\Filament\Resources\UserResource;
use App\Filament\Resources\UserResource\Pages\EditUser;
use App\Filament\Resources\UserResource\Pages\ListUsers;
use App\Modules\Auth\Models\User;
use App\Modules\Catalog\Models\City;
use Livewire\Livewire;

/*
| Пользователи: блокировка/разблокировка, редактирование name/city,
| поиск по телефону. Физическое удаление запрещено.
*/

beforeEach(function () {
    $this->admin = User::factory()->admin()->create();
    $this->actingAs($this->admin);
});

it('blocks an active user via table action', function () {
    $user = User::factory()->create();

    Livewire::test(ListUsers::class)
        ->callTableAction('block', $user)
        ->assertNotified();

    expect($user->fresh()->status)->toBe(UserStatus::Blocked);
});

it('unblocks a blocked user via table action', function () {
    $user = User::factory()->blocked()->create();

    Livewire::test(ListUsers::class)
        ->callTableAction('unblock', $user)
        ->assertNotified();

    expect($user->fresh()->status)->toBe(UserStatus::Active);
});

it('never exposes physical deletion', function () {
    $user = User::factory()->create();

    expect(UserResource::canDelete($user))->toBeFalse()
        ->and(UserResource::canCreate())->toBeFalse();

    Livewire::test(ListUsers::class)
        ->assertTableActionDoesNotExist('delete');
});

it('edits name and city only', function () {
    $city = City::factory()->create(['name_ru' => 'Душанбе']);
    $user = User::factory()->create(['name' => 'Старое имя']);

    Livewire::test(EditUser::class, ['record' => $user->id])
        ->fillForm(['name' => 'Новое имя', 'city_id' => $city->id])
        ->call('save')
        ->assertHasNoFormErrors();

    $fresh = $user->fresh();

    expect($fresh->name)->toBe('Новое имя')
        ->and($fresh->city_id)->toBe($city->id)
        ->and($fresh->phone)->toBe($user->phone);
});

it('searches users by phone', function () {
    $target = User::factory()->create(['phone' => '+992901234567']);
    $other = User::factory()->create();

    Livewire::test(ListUsers::class)
        ->searchTable('901234567')
        ->assertCanSeeTableRecords([$target])
        ->assertCanNotSeeTableRecords([$other]);
});

it('never blocks a panel operator or the current admin', function () {
    $moderator = User::factory()->create(['role' => 'moderator']);
    $otherAdmin = User::factory()->admin()->create();

    Livewire::test(ListUsers::class)
        ->assertTableActionHidden('block', $this->admin)
        ->assertTableActionHidden('block', $otherAdmin)
        ->assertTableActionHidden('block', $moderator);
});
