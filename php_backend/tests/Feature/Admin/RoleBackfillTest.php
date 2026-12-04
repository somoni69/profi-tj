<?php

declare(strict_types=1);

use App\Enums\AdminRole;
use App\Modules\Auth\Models\User;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;

/*
| Миграция ролей (долг M15): backfill is_admin = true → role = 'admin'.
*/

it('backfills role=admin for legacy users with is_admin = true', function (): void {
    $migration = 'database/migrations/2026_12_04_000002_add_role_to_users_table.php';

    // Откатываем миграцию ролей: проверяем именно backfill, а не схему.
    $this->artisan('migrate:rollback', ['--path' => $migration])->assertSuccessful();

    $id = (string) Str::uuid7();

    DB::table('users')->insert([
        'id' => $id,
        'phone' => '+99290000001',
        'name' => 'Legacy Admin',
        'active_role' => 'client',
        'is_specialist_activated' => false,
        'locale' => 'ru',
        'status' => 'active',
        'is_admin' => true,
        'created_at' => now(),
        'updated_at' => now(),
    ]);

    $this->artisan('migrate', ['--path' => $migration])->assertSuccessful();

    $user = User::withTrashed()->findOrFail($id);

    expect($user->role)->toBe(AdminRole::Admin)
        ->and($user->is_admin)->toBeTrue();
});

it('keeps ordinary users on the client role', function (): void {
    $user = User::factory()->create();

    expect($user->role)->toBe(AdminRole::Client)
        ->and($user->is_admin)->toBeFalse();
});
