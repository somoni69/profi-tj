<?php

declare(strict_types=1);

namespace App\Modules\Specialist\Http\Requests;

use App\Modules\Specialist\Support\SocialHandle;
use Closure;
use Illuminate\Foundation\Http\FormRequest;

class UpdateSpecialistSocialsRequest extends FormRequest
{
    public function authorize(): bool
    {
        return (bool) $this->user()?->is_specialist_activated;
    }

    /**
     * @return array<string, mixed>
     */
    public function rules(): array
    {
        return [
            'instagram' => [
                'bail', 'present', 'nullable', 'string', 'max:200',
                function (string $attribute, mixed $value, Closure $fail): void {
                    if (SocialHandle::instagram((string) $value) === null) {
                        $fail('Укажите имя в Instagram: до 30 символов, латинские буквы, цифры, точка и подчёркивание.');
                    }
                },
            ],
            'telegram' => [
                'bail', 'present', 'nullable', 'string', 'max:200',
                function (string $attribute, mixed $value, Closure $fail): void {
                    if (SocialHandle::telegram((string) $value) === null) {
                        $fail('Укажите имя в Telegram: от 5 до 32 символов, латинские буквы, цифры и подчёркивание, первой идёт буква.');
                    }
                },
            ],
        ];
    }

    /**
     * @return array<string, string>
     */
    public function attributes(): array
    {
        return ['instagram' => 'Instagram', 'telegram' => 'Telegram'];
    }

    public function instagram(): ?string
    {
        $value = $this->validated('instagram');

        return $value === null ? null : SocialHandle::instagram($value);
    }

    public function telegram(): ?string
    {
        $value = $this->validated('telegram');

        return $value === null ? null : SocialHandle::telegram($value);
    }
}
