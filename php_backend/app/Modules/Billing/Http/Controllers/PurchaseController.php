<?php

declare(strict_types=1);

namespace App\Modules\Billing\Http\Controllers;

use App\Modules\Billing\Http\Requests\StorePurchaseRequest;
use App\Modules\Billing\Http\Resources\PurchaseResource;
use App\Modules\Billing\Models\Purchase;
use App\Modules\Billing\Models\ResponseAccount;
use App\Modules\Billing\Services\PurchaseService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class PurchaseController
{
    /**
     * GET /plans — цены и пакеты, доступны гостю.
     */
    public function plans(): JsonResponse
    {
        return response()->json([
            'data' => [
                'chat_price_tjs' => (string) config('profi.billing.chat_price_tjs'),
                'plans' => array_values((array) config('profi.billing.plans')),
                'payments_enabled' => filled(config('profi.billing.payment_details')),
            ],
        ]);
    }

    /**
     * GET /purchases — остаток откликов, реквизиты и свои заявки.
     */
    public function index(Request $request): JsonResponse
    {
        $userId = $request->user()->id;
        $account = ResponseAccount::query()->find($userId);

        $purchases = Purchase::query()
            ->where('user_id', $userId)
            ->latest()
            ->orderByDesc('id')
            ->limit(50)
            ->get();

        return response()->json([
            'data' => [
                'responses_left' => $account?->responses_left ?? 0,
                'company_until' => $account?->companyActive() ? $account->company_until->toIso8601String() : null,
                'payment_details' => config('profi.billing.payment_details') ?: null,
                'purchases' => PurchaseResource::collection($purchases)->resolve($request),
            ],
        ]);
    }

    public function store(StorePurchaseRequest $request, PurchaseService $purchases): JsonResponse
    {
        $purchase = $purchases->request($request->user(), $request->validated());

        return (new PurchaseResource($purchase))->response()->setStatusCode(201);
    }
}
