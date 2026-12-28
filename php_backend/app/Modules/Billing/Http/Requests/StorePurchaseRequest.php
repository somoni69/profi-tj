<?php

declare(strict_types=1);

namespace App\Modules\Billing\Http\Requests;

use App\Enums\PurchaseKind;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

class StorePurchaseRequest extends FormRequest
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
        return [
            'kind' => ['required', Rule::enum(PurchaseKind::class)],
            'plan_code' => ['nullable', 'required_if:kind,responses', 'string', 'max:30'],
            'specialist_id' => ['nullable', 'required_if:kind,chat', 'uuid'],
            // Название компании и контакт либо последние цифры карты.
            'comment' => ['nullable', 'required_if:kind,company', 'string', 'max:500'],
        ];
    }
}
