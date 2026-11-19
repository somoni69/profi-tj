<?php

declare(strict_types=1);

namespace App\Modules\Orders\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;

class StoreBidRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    /**
     * @return array<string, mixed>
     */
    public function rules(): array
    {
        return [
            'proposed_price_tjs' => ['nullable', 'numeric', 'min:0', 'max:99999999.99'],
            'message' => ['required', 'string', 'max:2000'],
        ];
    }
}