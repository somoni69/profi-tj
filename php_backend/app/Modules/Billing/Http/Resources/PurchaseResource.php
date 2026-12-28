<?php

declare(strict_types=1);

namespace App\Modules\Billing\Http\Resources;

use App\Modules\Billing\Models\Purchase;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * @mixin Purchase
 */
class PurchaseResource extends JsonResource
{
    /**
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'kind' => $this->kind->value,
            'plan_code' => $this->plan_code,
            'specialist_id' => $this->specialist_id,
            'amount_tjs' => $this->amount_tjs,
            'responses' => $this->responses,
            'period_days' => $this->period_days,
            'status' => $this->status->value,
            'reject_reason' => $this->reject_reason,
            'created_at' => $this->created_at?->toIso8601String(),
        ];
    }
}
