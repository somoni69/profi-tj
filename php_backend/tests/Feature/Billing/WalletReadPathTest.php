<?php

declare(strict_types=1);

use App\Modules\Auth\Models\User;
use App\Modules\Billing\Contracts\WalletServiceInterface;
use App\Modules\Billing\Models\Wallet;
use Illuminate\Support\Facades\DB;

/*
| M2: GET /wallet на каждый запрос вызывал createWallet() — безусловный INSERT
| с откатом по unique-конфликту. Чтение не должно писать в БД.
*/

it('reads an existing wallet without inserting', function (): void {
    $user = User::factory()->create();
    $wallet = app(WalletServiceInterface::class)->createWallet($user);

    DB::flushQueryLog();
    DB::enableQueryLog();

    $this->actingAs($user, 'sanctum')
        ->getJson('/api/v1/wallet')
        ->assertOk()
        ->assertJsonPath('data.balance_tjs', '0.00')
        ->assertJsonPath('data.bonus_balance_tjs', '0.00');

    $inserts = collect(DB::getQueryLog())
        ->filter(fn (array $query): bool => str_contains(strtolower($query['query']), 'insert into "wallets"'));

    expect($inserts)->toHaveCount(0)
        ->and(Wallet::query()->count())->toBe(1)
        ->and($wallet->id)->toBe(Wallet::query()->first()->id);
});

it('still creates the wallet when it is missing', function (): void {
    $user = User::factory()->create();

    expect(Wallet::query()->count())->toBe(0);

    $this->actingAs($user, 'sanctum')
        ->getJson('/api/v1/wallet')
        ->assertOk()
        ->assertJsonPath('data.balance_tjs', '0.00');

    expect(Wallet::query()->where('user_id', $user->id)->count())->toBe(1);
});

it('returns the same wallet on repeated reads', function (): void {
    $user = User::factory()->create();

    $this->actingAs($user, 'sanctum')->getJson('/api/v1/wallet')->assertOk();
    $this->actingAs($user, 'sanctum')->getJson('/api/v1/wallet')->assertOk();

    expect(Wallet::query()->where('user_id', $user->id)->count())->toBe(1);
});
