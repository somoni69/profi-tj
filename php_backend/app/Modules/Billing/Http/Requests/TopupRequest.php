<?php

declare(strict_types=1);

namespace App\Modules\Billing\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

class TopupRequest extends FormRequest
{
    public function authorize(): bool
    {
        return $this->user() !== null;
    }

    /**
     * @return array<string, mixed>
     */
    public function rules(): array
    {
        $min = (float) config('profi.billing.min_topup_tjs', '10.00');

        return [
            'amount_tjs' => ['required', 'numeric', 'decimal:0,2', 'min:'.$min],
            'provider' => ['required', 'string', Rule::in(array_keys(config('profi.payments.providers', [])))],
        ];
    }

    /**
     * @return array<string, string>
     */
    public function messages(): array
    {
        return [
            'amount_tjs.min' => 'Минимальная сумма пополнения — '.config('profi.billing.min_topup_tjs', '10.00').' TJS.',
        ];
    }
}