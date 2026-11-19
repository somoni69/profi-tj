<?php

declare(strict_types=1);

namespace App\Modules\Verification\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;

class StorePassportRequest extends FormRequest
{
    public function authorize(): bool
    {
        // Подавать паспорт может только активированный мастер.
        return (bool) $this->user()?->is_specialist_activated;
    }

    /**
     * @return array<string, mixed>
     */
    public function rules(): array
    {
        return [
            'passport_front' => ['required', 'file', 'mimes:jpeg,jpg,png', 'max:5120'],
            'passport_selfie' => ['required', 'file', 'mimes:jpeg,jpg,png', 'max:5120'],
        ];
    }
}
