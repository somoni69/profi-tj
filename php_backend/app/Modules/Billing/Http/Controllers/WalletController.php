<?php

declare(strict_types=1);

namespace App\Modules\Billing\Http\Controllers;

use App\Modules\Billing\Contracts\WalletServiceInterface;
use App\Modules\Billing\Http\Resources\WalletTransactionResource;
use App\Modules\Billing\Models\Wallet;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class WalletController
{
    public function __construct(
        private readonly WalletServiceInterface $wallets,
    ) {}

    /**
     * GET /api/v1/wallet — балансы + пагинированная история ledger.
     */
    public function show(Request $request): JsonResponse
    {
        // Чтение — без записи (аудит M2): createWallet() на каждый GET безусловно
        // делал INSERT и ловил unique-конфликт, чтобы откатиться к SELECT.
        $wallet = Wallet::query()->where('user_id', $request->user()->id)->first()
            ?? $this->wallets->createWallet($request->user());

        $transactions = $wallet->transactions()
            ->orderByDesc('created_at')
            ->orderByDesc('id')
            ->paginate(20);

        return response()->json([
            'data' => [
                'balance_tjs' => $wallet->balance_tjs,
                'bonus_balance_tjs' => $wallet->bonus_balance_tjs,
                'transactions' => WalletTransactionResource::collection($transactions)
                    ->response()
                    ->getData(true),
            ],
        ]);
    }
}
