<?php

declare(strict_types=1);

namespace App\Modules\Auth\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;

class UpdateProfileRequest extends FormRequest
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
            // Имя видно всем до обмена контактами: телефон в нём обходил бы
            // платное открытие контакта.
            'name' => ['required', 'string', 'min:2', 'max:120', 'not_regex:/(\d\D*){5,}/u'],
        ];
    }

    /**
     * @return array<string, string>
     */
    public function messages(): array
    {
        return [
            'name.not_regex' => 'В имени нельзя указывать номер телефона.',
        ];
    }
}
