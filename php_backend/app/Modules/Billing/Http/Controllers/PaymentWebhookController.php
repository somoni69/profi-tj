<?php

declare(strict_types=1);

namespace App\Modules\Billing\Http\Controllers;

use App\Modules\Billing\Services\PaymentService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class PaymentWebhookController
{
    public function __construct(
        private readonly PaymentService $payments,
    ) {}

    /**
     * POST /api/v1/webhooks/payments/{provider} — public, без auth.
     * Безопасность: HMAC-SHA256 подпись X-Signature от raw body.
     */
    public function __invoke(Request $request, string $provider): JsonResponse
    {
        // Разбор JSON — внутри PaymentService, после проверки подписи.
        $invoice = $this->payments->handleWebhook(
            $provider,
            $request->getContent(),
            $request->header('X-Signature'),
        );

        return response()->json([
            'data' => [
                'invoice_id' => $invoice->id,
                'status' => $invoice->status->value,
            ],
        ]);
    }
}
