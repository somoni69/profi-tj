<?php

declare(strict_types=1);

use App\Modules\Auth\Models\User;
use App\Modules\Billing\Contracts\WalletServiceInterface;
use App\Modules\Billing\DTOs\BidCharge;
use App\Modules\Billing\Models\Wallet;
use App\Modules\Billing\Models\WalletTransaction;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Log;
use Illuminate\Support\Str;

beforeEach(function (): void {
    $wallets = app(WalletServiceInterface::class);

    $this->master = User::factory()->specialist()->create();
    $wallets->creditTopup($this->master, '100.10', (string) Str::uuid7(), 'test');
    $wallets->chargeForBid(new BidCharge(
        specialistId: $this->master->id,
        orderId: (string) Str::uuid7(),
        amountTjs: '5.05',
        orderTitle: 'Кран',
    ));

    // Пустой кошелёк без единой строки ledger — тоже сходится.
    $wallets->createWallet(User::factory()->create());
});

it('passes when every balance equals its ledger', function (): void {
    Log::spy();

    $this->artisan('billing:audit-wallets')
        ->expectsOutputToContain('проверено 2, расхождений 0')
        ->assertSuccessful();

    Log::shouldNotHaveReceived('critical');
});

it('reports a balance changed past the ledger and does not fix it', function (string $column): void {
    Log::spy();
    DB::table('wallets')->where('user_id', $this->master->id)->update([$column => '999.00']);
    $rows = WalletTransaction::query()->count();

    $this->artisan('billing:audit-wallets')
        ->expectsOutputToContain('расхождений 1')
        ->assertFailed();

    Log::shouldHaveReceived('critical')
        ->once()
        ->withArgs(fn (string $message, array $context): bool => $message === 'wallet.ledger_mismatch'
            && $context['user_id'] === $this->master->id);

    expect(Wallet::query()->findOrFail($this->master->id)->{$column})->toBe('999.00')
        ->and(WalletTransaction::query()->count())->toBe($rows);
})->with(['balance_tjs', 'bonus_balance_tjs']);
