<?php

declare(strict_types=1);

namespace App\Modules\Verification\Http\Controllers;

use App\Modules\Verification\Http\Requests\StorePassportRequest;
use App\Modules\Verification\Services\PassportVerificationService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class VerificationController
{
    public function __construct(
        private readonly PassportVerificationService $verifications,
    ) {}

    /**
     * POST /verification/passport — multipart passport_front + passport_selfie.
     */
    public function store(StorePassportRequest $request): JsonResponse
    {
        $verification = $this->verifications->submit(
            $request->user(),
            $request->file('passport_front'),
            $request->file('passport_selfie'),
        );

        return response()->json([
            'data' => ['status' => $verification->status->value],
        ]);
    }

    /**
     * GET /verification/status — none|pending|approved|rejected (+rejection_reason).
     */
    public function status(Request $request): JsonResponse
    {
        return response()->json([
            'data' => $this->verifications->statusFor($request->user()),
        ]);
    }
}
