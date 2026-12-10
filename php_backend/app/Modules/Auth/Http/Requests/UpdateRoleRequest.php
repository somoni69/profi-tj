<?php

declare(strict_types=1);

namespace App\Modules\Auth\Http\Requests;

use App\Enums\UserRole;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

class UpdateRoleRequest extends FormRequest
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
            'active_role' => ['required', 'string', Rule::enum(UserRole::class)],
        ];
    }
}
