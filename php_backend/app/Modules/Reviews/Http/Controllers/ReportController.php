<?php

declare(strict_types=1);

namespace App\Modules\Reviews\Http\Controllers;

use App\Modules\Reviews\Http\Requests\StoreReportRequest;
use App\Modules\Reviews\Services\ReviewService;
use Illuminate\Http\JsonResponse;

class ReportController
{
    public function __construct(
        private readonly ReviewService $reviews,
    ) {}

    /**
     * POST /reports — жалоба UGC-модерации (Guideline 1.2).
     */
    public function store(StoreReportRequest $request): JsonResponse
    {
        $report = $this->reviews->createReport($request->user(), $request->validated());

        return response()->json([
            'data' => [
                'id' => $report->id,
                'reportable_type' => $report->reportable_type,
                'reportable_id' => $report->reportable_id,
                'reason' => $report->reason->value,
                'status' => $report->status->value,
                'created_at' => $report->created_at?->toIso8601String(),
            ],
        ], 201);
    }
}
