<?php

declare(strict_types=1);

namespace App\Modules\Specialist\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;

class UpdateSpecialistProfileRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true; // доступ проверяет контроллер (is_specialist_activated)
    }

    /**
     * @return array<string, mixed>
     */
    public function rules(): array
    {
        return [
            'bio' => ['nullable', 'string', 'max:5000'],
            'experience_years' => ['nullable', 'integer', 'min:0', 'max:60'],
            'base_latitude' => ['nullable', 'numeric', 'between:-90,90'],
            'base_longitude' => ['nullable', 'numeric', 'between:-180,180'],
            'service_radius_km' => ['nullable', 'integer', 'min:1', 'max:200'],
            'is_available' => ['nullable', 'boolean'],
            'city_id' => ['nullable', 'uuid', 'exists:cities,id'],
        ];
    }
}
