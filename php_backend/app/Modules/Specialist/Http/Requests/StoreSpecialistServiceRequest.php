<?php

declare(strict_types=1);

namespace App\Modules\Specialist\Http\Requests;

use App\Enums\PriceUnit;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

class StoreSpecialistServiceRequest extends FormRequest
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
            'category_id' => ['required', 'uuid', 'exists:categories,id'],
            'price_from_tjs' => ['required', 'numeric', 'min:0', 'max:99999999.99'],
            'price_unit' => ['required', Rule::enum(PriceUnit::class)],
            'comment' => ['nullable', 'string', 'max:255'],
        ];
    }
}