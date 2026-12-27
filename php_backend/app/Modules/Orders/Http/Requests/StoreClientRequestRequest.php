<?php

declare(strict_types=1);

namespace App\Modules\Orders\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;

class StoreClientRequestRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true; // public: форма сайта без авторизации
    }

    /**
     * @return array<string, mixed>
     */
    public function rules(): array
    {
        return [
            'phone' => ['required', 'string', 'regex:/^\+992\d{9}$/'],
            'city_slug' => ['required', 'string', 'exists:cities,slug'],
            'category_slug' => ['required', 'string', 'exists:categories,slug'],
            'description' => ['required', 'string', 'min:5', 'max:1000'],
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
