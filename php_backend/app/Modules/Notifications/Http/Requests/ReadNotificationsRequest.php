<?php

declare(strict_types=1);

namespace App\Modules\Notifications\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;

class ReadNotificationsRequest extends FormRequest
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
            // Пустой список — ошибка, а не «отметить все»: иначе сбой клиента
            // погасил бы всю ленту.
            'ids' => ['sometimes', 'array', 'min:1', 'max:100'],
            'ids.*' => ['uuid'],
        ];
    }
}
