<?php

declare(strict_types=1);

use App\Modules\Auth\Models\User;

/*
| Админ-панель /admin: доступ только is_admin && status active
| (User::canAccessPanel), локаль ru, бренд «Profi TJ Admin».
*/

it('redirects guests to the admin login page', function () {
    $this->get('/admin')->assertRedirect(route('filament.admin.auth.login'));
});

it('forbids non-admin users with 403', function () {
    $this->actingAs(User::factory()->create());

    $this->get('/admin')->assertForbidden();
});

it('forbids blocked admins with 403', function () {
    $this->actingAs(User::factory()->admin()->blocked()->create());

    $this->get('/admin')->assertForbidden();
});

it('allows active admins and shows the brand', function () {
    $this->actingAs(User::factory()->admin()->create());

    $this->get('/admin')
        ->assertOk()
        ->assertSee('Profi TJ Admin');
});

it('renders the panel in russian locale', function () {
    $this->actingAs(User::factory()->admin()->create());

    $this->get('/admin')->assertOk();

    expect(app()->getLocale())->toBe('ru');
});
