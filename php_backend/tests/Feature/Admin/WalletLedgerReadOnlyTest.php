<?php

declare(strict_types=1);

use App\Filament\Resources\WalletTransactionResource;
use App\Filament\Resources\WalletTransactionResource\Pages\ListWalletTransactions;
use App\Modules\Auth\Models\User;
use App\Modules\Billing\Models\WalletTransaction;
use Livewire\Livewire;

/*
| Ledger в админке строго READ-ONLY: никаких create/edit/delete.
*/

beforeEach(function () {
    $this->actingAs(User::factory()->admin()->create());
});

it('forbids create, edit and delete on the ledger resource', function () {
    $transaction = WalletTransaction::factory()->create();

    expect(WalletTransactionResource::canCreate())->toBeFalse()
        ->and(WalletTransactionResource::canEdit($transaction))->toBeFalse()
        ->and(WalletTransactionResource::canDelete($transaction))->toBeFalse()
        ->and(WalletTransactionResource::canDeleteAny())->toBeFalse();
});

it('registers only index and view pages', function () {
    expect(array_keys(WalletTransactionResource::getPages()))->toBe(['index', 'view']);
});

it('renders the ledger table without edit or delete actions', function () {
    $transaction = WalletTransaction::factory()->create([
        'amount_tjs' => '50.00',
        'description' => 'Пополнение через Smartpay',
    ]);

    Livewire::test(ListWalletTransactions::class)
        ->assertOk()
        ->assertCanSeeTableRecords([$transaction])
        ->assertTableActionDoesNotExist('edit')
        ->assertTableActionDoesNotExist('delete')
        ->assertActionDoesNotExist('create');
});

it('shows the amount summary', function () {
    WalletTransaction::factory()->create(['amount_tjs' => '50.00']);
    WalletTransaction::factory()->create(['amount_tjs' => '-5.00']);

    Livewire::test(ListWalletTransactions::class)
        ->assertOk()
        ->assertSee('Сумма, TJS')
        ->assertSee('45');
});

it('filters the ledger by type', function () {
    $topup = WalletTransaction::factory()->create(['type' => 'topup']);
    $charge = WalletTransaction::factory()->create(['type' => 'bid_charge', 'amount_tjs' => '-5.00']);

    Livewire::test(ListWalletTransactions::class)
        ->filterTable('type', 'bid_charge')
        ->assertCanSeeTableRecords([$charge])
        ->assertCanNotSeeTableRecords([$topup]);
});
