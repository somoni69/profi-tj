<?php

declare(strict_types=1);

use App\Modules\Auth\Models\User;
use Laravel\Sanctum\Sanctum;

/*
| M9/M10/M25/L12 (аудит 27.11.2026): попытки OTP на номер, дневной лимит
| не обходится спуфингом IP, смена локали, /user без is_admin.
*/

it('keeps verify attempts across code resends (M9: 5 на номер, не на код)', function () {
    $phone = '+992900000001';

    $this->postJson('/api/v1/auth/send-otp', ['phone' => $phone])->assertStatus(202);

    for ($i = 0; $i < 3; $i++) {
        $this->postJson('/api/v1/auth/verify-otp', ['phone' => $phone, 'code' => '0000'])
            ->assertStatus(422);
    }

    $this->travel(61)->seconds();
    $this->postJson('/api/v1/auth/send-otp', ['phone' => $phone])->assertStatus(202);

    for ($i = 0; $i < 2; $i++) {
        $this->postJson('/api/v1/auth/verify-otp', ['phone' => $phone, 'code' => '0000'])
            ->assertStatus(422);
    }

    // Шестая попытка суммарно — лимит, хотя код свежий.
    $this->postJson('/api/v1/auth/verify-otp', ['phone' => $phone, 'code' => '0000'])
        ->assertStatus(429);
});

it('verify-otp throttled per IP even when each request uses a fresh phone', function () {
    for ($i = 0; $i < 30; $i++) {
        $phone = '+992'.(900000000 + $i);
        $this->postJson('/api/v1/auth/send-otp', ['phone' => $phone])->assertStatus(202);
        $this->postJson('/api/v1/auth/verify-otp', ['phone' => $phone, 'code' => '0000'])
            ->assertStatus(422);
    }

    $phone = '+992900000099';
    $this->postJson('/api/v1/auth/send-otp', ['phone' => $phone])->assertStatus(202);
    $this->postJson('/api/v1/auth/verify-otp', ['phone' => $phone, 'code' => '0000'])
        ->assertStatus(429);
});

it('daily OTP limit follows the phone, not a spoofable IP (M10)', function () {
    $phone = '+992900000003';

    for ($i = 0; $i < 5; $i++) {
        $this->postJson('/api/v1/auth/send-otp', ['phone' => $phone], ['X-Forwarded-For' => "203.0.113.{$i}"])
            ->assertStatus(202);
        $this->travel(61)->seconds();
    }

    $this->postJson('/api/v1/auth/send-otp', ['phone' => $phone], ['X-Forwarded-For' => '203.0.113.99'])
        ->assertStatus(429);
});

it('allows changing locale after registration (M25)', function () {
    $user = User::factory()->create(['locale' => 'ru']);
    Sanctum::actingAs($user);

    $this->patchJson('/api/v1/auth/locale', ['locale' => 'tg'])
        ->assertOk()
        ->assertJsonPath('data.locale', 'tg');

    expect($user->fresh()->locale)->toBe('tg');

    $this->patchJson('/api/v1/auth/locale', ['locale' => 'en'])
        ->assertStatus(422);
});

it('parses compound Accept-Language on registration (M25)', function () {
    $phone = '+992900000004';

    $this->postJson('/api/v1/auth/send-otp', ['phone' => $phone], ['Accept-Language' => 'tg-TJ,ru;q=0.9'])
        ->assertStatus(202);

    $this->postJson('/api/v1/auth/verify-otp', ['phone' => $phone, 'code' => '1111'], ['Accept-Language' => 'tg-TJ,ru;q=0.9'])
        ->assertOk()
        ->assertJsonPath('data.user.locale', 'tg');
});

it('GET /user returns a resource without is_admin (L12)', function () {
    Sanctum::actingAs(User::factory()->admin()->create());

    $this->getJson('/api/v1/user')
        ->assertOk()
        ->assertJsonMissingPath('is_admin')
        ->assertJsonMissingPath('data.is_admin');
});