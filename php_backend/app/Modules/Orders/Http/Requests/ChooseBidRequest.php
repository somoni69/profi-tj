<?php

declare(strict_types=1);

namespace App\Modules\Orders\Http\Requests;

use App\Modules\Orders\Http\Requests\Concerns\AcceptsIdempotencyKey;
use Illuminate\Foundation\Http\FormRequest;

/**
 * Выбор мастера / открытие контактов: {bid_id}.
 * Idempotency-Key читает открытие контакта (денежная мутация).
 */
class ChooseBidRequest extends FormRequest
{
    use AcceptsIdempotencyKey;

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
            'bid_id' => ['required', 'uuid'],
            ...$this->idempotencyKeyRules(),
        ];
    }

    /**
     * @return array<string, string>
     */
    public function messages(): array
    {
        return $this->idempotencyKeyMessages();
    }
}
