<?php

declare(strict_types=1);

use App\Modules\Billing\Models\WalletTransaction;
use Illuminate\Support\Facades\Schema;

/*
| Wave-1: wallet_transactions — неизменяемый ledger.
| Только created_at; UPDATE/DELETE запрещены на уровне модели.
*/

it('has created_at but no updated_at column', function () {
    expect(Schema::hasColumn('wallet_transactions', 'created_at'))->toBeTrue()
        ->and(Schema::hasColumn('wallet_transactions', 'updated_at'))->toBeFalse();
});

it('sets created_at automatically on insert', function () {
    $tx = WalletTransaction::factory()->create();

    expect($tx->created_at)->not->toBeNull()
        ->and($tx->updated_at)->toBeNull();
});

it('forbids updating a ledger row', function () {
    $tx = WalletTransaction::factory()->create();

    $tx->amount_tjs = '999.00';
    $tx->save();
})->throws(RuntimeException::class, 'immutable ledger');

it('forbids deleting a ledger row', function () {
    $tx = WalletTransaction::factory()->create();

    $tx->delete();
})->throws(RuntimeException::class, 'immutable ledger');

it('keeps the original row after a forbidden update attempt', function () {
    $tx = WalletTransaction::factory()->create(['amount_tjs' => '50.00']);

    try {
        $tx->update(['amount_tjs' => '1.00']);
    } catch (RuntimeException) {
        // ожидаемо
    }

    expect($tx->fresh()->amount_tjs)->toBe('50.00');
});
