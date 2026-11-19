<?php

declare(strict_types=1);

namespace App\Modules\Billing\Http\Controllers;

use App\Modules\Billing\Services\PaymentService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Validation\ValidationException;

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
        $rawBody = $request->getContent();
        $payload = json_decode($rawBody, true);

        if (! is_array($payload)) {
            throw ValidationException::withMessages([
                'body' => ['Тело вебхука должно быть JSON-объектом.'],
            ]);
        }

        foreach (['invoice_id', 'provider_invoice_id', 'amount_tjs', 'status'] as $field) {
            if (! isset($payload[$field]) || ! is_scalar($payload[$field])) {
                throw ValidationException::withMessages([
                    $field => ["Поле {$field} обязательно."],
                ]);
            }
        }

        $invoice = $this->payments->handleWebhook(
            $provider,
            $rawBody,
            $request->header('X-Signature'),
            $payload,
        );

        return response()->json([
            'data' => [
                'invoice_id' => $invoice->id,
                'status' => $invoice->status->value,
            ],
        ]);
    }
}