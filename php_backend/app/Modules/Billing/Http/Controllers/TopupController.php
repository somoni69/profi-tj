<?php

declare(strict_types=1);

namespace App\Modules\Billing\Http\Controllers;

use App\Modules\Billing\Http\Requests\TopupRequest;
use App\Modules\Billing\Services\PaymentService;
use Illuminate\Http\JsonResponse;

class TopupController
{
    public function __construct(
        private readonly PaymentService $payments,
    ) {}

    /**
     * POST /api/v1/wallet/topup — инвойс пополнения + checkout_url провайдера.
     */
    public function store(TopupRequest $request): JsonResponse
    {
        $invoice = $this->payments->createTopupInvoice(
            $request->user(),
            (string) $request->validated('amount_tjs'),
            (string) $request->validated('provider'),
        );

        return response()->json([
            'data' => [
                'invoice_id' => $invoice->id,
                'checkout_url' => $invoice->checkout_url,
                'amount_tjs' => $invoice->amount_tjs,
            ],
        ], 201);
    }
}