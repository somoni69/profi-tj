<?php

declare(strict_types=1);

namespace App\Modules\Specialist\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;

class StoreMasterLeadRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true; // public: форма лендинга без авторизации
    }

    /**
     * @return array<string, mixed>
     */
    public function rules(): array
    {
        return [
            'name' => ['required', 'string', 'max:120'],
            'phone' => ['required', 'string', 'regex:/^\+992\d{9}$/'],
            'city_slug' => ['required', 'string', 'exists:cities,slug'],
            'category_slug' => ['required', 'string', 'exists:categories,slug'],
            'experience_years' => ['nullable', 'integer', 'min:0', 'max:60'],
            'comment' => ['nullable', 'string', 'max:500'],
        ];
    }

    /**
     * @return array<string, string>
     */
    public function messages(): array
    {
        return [
            'phone.regex' => 'Телефон должен быть в формате +992XXXXXXXXX.',
        ];
    }
}
