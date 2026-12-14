<?php

declare(strict_types=1);

namespace App\Modules\Auth\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;

class UpdateFcmTokenRequest extends FormRequest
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
            // present + nullable: поле обязано присутствовать в теле, но
            // null — легальная очистка токена при logout (клиент шлёт null,
            // пока access token ещё жив). Отсутствующий ключ — по-прежнему
            // 422, пустая строка middleware превращает в null.
            'fcm_token' => ['present', 'nullable', 'string', 'max:4096'],
        ];
    }
}
