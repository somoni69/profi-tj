<?php

declare(strict_types=1);

use App\Filament\Auth\Login;
use App\Modules\Auth\Models\User;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\RateLimiter;
use Livewire\Livewire;

/*
| Вход в /admin по телефону + OTP (App\Filament\Auth\Login).
| В testing OtpService генерирует фиксированный код 1111
| (config profi.otp.fixed_code), доставка — LogOtpSender.
*/

it('renders the admin login page with phone and code fields', function () {
    $this->get('/admin/login')
        ->assertOk()
        ->assertSee('Вход в админ-панель')
        ->assertSee('Телефон')
        ->assertSee('Код подтверждения')
        ->assertSee('Выслать код');
});

it('sendCode validates the phone format', function () {
    Livewire::test(Login::class)
        ->fillForm(['phone' => '12345'])
        ->call('sendCode')
        ->assertHasFormErrors(['phone']);

    expect(Cache::get('otp:12345'))->toBeNull();
});

it('sendCode sends the otp via OtpService and notifies', function () {
    $phone = '+992900000001';

    Livewire::test(Login::class)
        ->fillForm(['phone' => $phone])
        ->call('sendCode')
        ->assertHasNoFormErrors()
        ->assertNotified('Код отправлен');

    $entry = Cache::get("otp:{$phone}");

    expect($entry)->toBeArray()
        ->and($entry['hash'])->toBe(hash('sha256', '1111'))
        ->and(RateLimiter::attempts("otp:verify:{$phone}"))->toBe(0);
});

it('sendCode shows a warning notification on rate limit', function () {
    $phone = '+992900000002';

    Livewire::test(Login::class)
        ->fillForm(['phone' => $phone])
        ->call('sendCode')
        ->assertNotified('Код отправлен')
        ->call('sendCode')
        ->assertHasNoFormErrors()
        ->assertNotified('Слишком много запросов кода');
});

it('logs in an active admin with a valid otp and grants access to the dashboard', function () {
    $admin = User::factory()->admin()->create(['phone' => '+992900000003']);

    Livewire::test(Login::class)
        ->fillForm(['phone' => $admin->phone, 'code' => '1111'])
        ->call('sendCode')
        ->call('authenticate')
        ->assertHasNoFormErrors()
        ->assertRedirect();

    $this->assertAuthenticatedAs($admin);

    // OTP одноразовый: после успешного входа запись удалена.
    expect(Cache::get("otp:{$admin->phone}"))->toBeNull();

    $this->get('/admin')->assertOk()->assertSee('Profi TJ Admin');
});

it('rejects a non-admin user even with a valid otp', function () {
    $user = User::factory()->create(['phone' => '+992900000004']);

    Livewire::test(Login::class)
        ->fillForm(['phone' => $user->phone, 'code' => '1111'])
        ->call('sendCode')
        ->call('authenticate')
        ->assertHasFormErrors(['phone']);

    $this->assertGuest();
});

it('rejects a blocked admin even with a valid otp', function () {
    $admin = User::factory()->admin()->blocked()->create(['phone' => '+992900000005']);

    Livewire::test(Login::class)
        ->fillForm(['phone' => $admin->phone, 'code' => '1111'])
        ->call('sendCode')
        ->call('authenticate')
        ->assertHasFormErrors(['phone']);

    $this->assertGuest();
});

it('rejects a phone without a registered user', function () {
    $phone = '+992900000006';

    Livewire::test(Login::class)
        ->fillForm(['phone' => $phone, 'code' => '1111'])
        ->call('sendCode')
        ->call('authenticate')
        ->assertHasFormErrors(['phone']);

    $this->assertGuest();
});

it('does not log in with a wrong code', function () {
    $admin = User::factory()->admin()->create(['phone' => '+992900000007']);

    Livewire::test(Login::class)
        ->fillForm(['phone' => $admin->phone, 'code' => '9999'])
        ->call('sendCode')
        ->call('authenticate')
        ->assertHasFormErrors(['code']);

    $this->assertGuest();

    // Попытка ввода засчитана OtpService.
    expect(RateLimiter::attempts("otp:verify:{$admin->phone}"))->toBe(1);
});

it('does not log in without requesting a code first', function () {
    $admin = User::factory()->admin()->create(['phone' => '+992900000008']);

    Livewire::test(Login::class)
        ->fillForm(['phone' => $admin->phone, 'code' => '1111'])
        ->call('authenticate')
        ->assertHasFormErrors(['code']);

    $this->assertGuest();
});

it('requires phone and code on submit', function () {
    Livewire::test(Login::class)
        ->fillForm(['phone' => null, 'code' => null])
        ->call('authenticate')
        ->assertHasFormErrors(['phone' => 'required', 'code' => 'required']);

    $this->assertGuest();
});
